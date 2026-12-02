import 'dart:io';

import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../drift/generated/schema.dart';
import '../../support/database_fixture.dart';
import '../../support/persistence_fixture.dart';

void main() {
  late Directory directory;
  AppDatabase open() => AppDatabase.open(
    directory: () async => directory,
    temporaryDirectory: () async => Directory.systemTemp,
  );
  setUp(
    () => directory = Directory.systemTemp.createTempSync(
      'worksheet_persistence_',
    ),
  );
  tearDown(() => directory.delete(recursive: true));
  test('WS-AC18 fresh store initializes once with no calendar or financial samples', () async {
    final db = open();
    addTearDown(db.close);
    final f = DatabaseFixture(db);
    await db.ready();
    expect(await f.categories.getAll(), isEmpty);
    expect(await f.income.getAll(), isEmpty);
    expect(await f.expenses.getAll(), isEmpty);
    expect(
      File('${directory.path}/worksheet_calculator.sqlite').existsSync(),
      isTrue,
    );
    expect(
      File('${directory.path}/monthly_payment.sqlite').existsSync(),
      isFalse,
    );
    expect(
      (await db.customSelect('SELECT * FROM worksheet_initialization').get()),
      hasLength(1),
    );
    await db.validateDatabaseSchema(
      options: const ValidationOptions(validateDropped: true),
    );
  });
  test('WS-AC18 / WS-AC19 close/reopen preserves all source fields, counts, notes and exact summary', () async {
    final db = open();
    late String before;
    try {
      await populatePersistenceFixture(DatabaseFixture(db));
      before = await snapshot(db);
    } finally {
      await db.close();
    }
    final reopened = open();
    addTearDown(reopened.close);
    await reopened.ready();
    expect(await snapshot(reopened), before);
    final f = DatabaseFixture(reopened);
    final summary = await worksheetService(f).summary();
    expect(summary.balance, Money.parse('16000'));
    final phone = (await f.expenses.getAll()).singleWhere(
      (r) => r.name == 'Phone',
    );
    expect(phone.monthsRemaining, 6);
    expect(phone.notes, 'โทรศัพท์');
    expect((await f.expenses.getAll()).last.isCompleted, isTrue);
    expect(
      await reopened.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
    );
  });
  test('WS-RG15 unsupported destination version is rejected without resetting file/data', () async {
    final db = open();
    await DatabaseFixture(db).categories.create('Preserve');
    await db.close();
    final raw = sqlite3.open('${directory.path}/worksheet_calculator.sqlite');
    raw.execute('PRAGMA user_version=2');
    raw.close();
    final unsupported = open();
    try {
      await expectLater(unsupported.ready(), throwsA(anything));
    } finally {
      await unsupported.close();
    }
    final check = sqlite3.open('${directory.path}/worksheet_calculator.sqlite');
    try {
      expect(check.select('PRAGMA user_version').single.values.single, 2);
      expect(
        check.select('SELECT name FROM categories').single['name'],
        'Preserve',
      );
    } finally {
      check.close();
    }
  });
  test('WS-AC22 existing snapshot opens without data changes or invented cross-version migration', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final initialized = await verifier.schemaAt(1);
    final db = AppDatabase(initialized.newConnection());
    addTearDown(db.close);
    final f = DatabaseFixture(db);
    await populatePersistenceFixture(f);
    final before = await snapshot(db);
    await verifier.migrateAndValidate(
      db,
      1,
      options: const ValidationOptions(validateDropped: true),
    );
    expect(await snapshot(db), before);
  });
  test('WS-RG06 completed amount can remain max satang without contributing to expense sum', () async {
    final db = open();
    addTearDown(db.close);
    final f = DatabaseFixture(db);
    await f.seedCategories();
    await f.expenses.save(
      ExpenseItem(
        name: 'Completed',
        amount: Money.parse('92233720368547758.07'),
        type: ExpenseType.installment,
        monthsRemaining: 0,
        categoryId: f.root,
      ),
    );
    await f.expenses.save(f.expense());
    expect(
      (await worksheetService(f).summary()).expenses,
      Money.parse('1500.25'),
    );
  });

  test('WS-AC14 0.10 plus 0.20 stays exact for income and expenses across file reopen', () async {
    final db = open();
    try {
      final f = DatabaseFixture(db);
      await f.seedCategories();
      for (final amount in ['0.10', '0.20']) {
        await f.income.save(f.incomeRecord(amount: Money.parse(amount)));
        await f.expenses.save(f.expense(amount: Money.parse(amount)));
      }
    } finally {
      await db.close();
    }
    final reopened = open();
    try {
      final f = DatabaseFixture(reopened);
      expect((await f.income.getAll()).map((row) => row.amount.satang), [
        10,
        20,
      ]);
      expect((await f.expenses.getAll()).map((row) => row.amount.satang), [
        10,
        20,
      ]);
      final summary = await worksheetService(f).summary();
      expect(summary.income.format(), '0.30');
      expect(summary.expenses.format(), '0.30');
      expect(summary.balance, Money.zero);
    } finally {
      await reopened.close();
    }
  });

  test('WS-RG15 existing marker cannot hide corrupt destination constraints or foreign keys', () async {
    final db = open();
    await DatabaseFixture(db).categories.create('Preserve');
    await db.close();
    final raw = sqlite3.open('${directory.path}/worksheet_calculator.sqlite');
    raw.execute('DROP TRIGGER expense_root_insert');
    raw.execute(
      "INSERT INTO expense_items(name,amount_satang,type,category_id) VALUES('Orphan',100,'regular',999)",
    );
    raw.close();
    final broken = open();
    try {
      await expectLater(broken.ready(), throwsStateError);
    } finally {
      await broken.close();
    }
    final verify = sqlite3.open(
      '${directory.path}/worksheet_calculator.sqlite',
    );
    expect(
      verify.select('SELECT name FROM categories').single['name'],
      'Preserve',
    );
    expect(
      verify.select('SELECT name FROM expense_items').single['name'],
      'Orphan',
    );
    verify.close();
  });

  test('WS-RG15 destination quick_check rejects invalid saved amounts without clearing them', () async {
    final db = open();
    await DatabaseFixture(db).categories.create('Preserve');
    await db.close();
    final raw = sqlite3.open('${directory.path}/worksheet_calculator.sqlite');
    raw.execute('PRAGMA ignore_check_constraints=ON');
    raw.execute(
      "INSERT INTO income_items(name,amount_satang) VALUES('Corrupt',-1)",
    );
    raw.close();
    final broken = open();
    try {
      await expectLater(broken.ready(), throwsStateError);
    } finally {
      await broken.close();
    }
    final verify = sqlite3.open(
      '${directory.path}/worksheet_calculator.sqlite',
    );
    expect(
      verify
          .select('SELECT amount_satang FROM income_items')
          .single['amount_satang'],
      -1,
    );
    verify.close();
  });
}
