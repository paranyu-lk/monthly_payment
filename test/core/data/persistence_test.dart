import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../drift/generated/schema.dart';
import '../../support/database_fixture.dart';
import '../../support/persistence_fixture.dart';

Object rootCause(Object error) {
  while (error is DriftRemoteException) {
    error = error.remoteCause;
  }
  return error;
}

void main() {
  late Directory directory;

  AppDatabase open() => AppDatabase.open(
    directory: () async => directory,
    temporaryDirectory: () async => Directory.systemTemp,
  );

  setUp(
    () => directory = Directory.systemTemp.createTempSync(
      'monthly_payment_persistence_',
    ),
  );
  tearDown(() => directory.deleteSync(recursive: true));

  test(
    'AC24 fresh database is empty with version 1 and no sample financial data',
    () async {
      final db = open();
      addTearDown(db.close);
      final f = DatabaseFixture(db);
      expect(await f.categories.getAll(), isEmpty);
      expect(await f.recurring.getTemplates(), isEmpty);
      expect(await f.expenses.getForMonth(YearMonth(2027, 1)), isEmpty);
      expect(await f.income.getForMonth(YearMonth(2027, 1)), isEmpty);
      expect(
        (await db.customSelect('PRAGMA user_version').getSingle()).read<int>(
          'user_version',
        ),
        1,
      );
      expect(
        File('${directory.path}/monthly_payment.sqlite').existsSync(),
        isTrue,
      );
      await db.validateDatabaseSchema(
        options: const ValidationOptions(validateDropped: true),
      );
    },
  );

  test('AC23 / AC24 / RG08 reopen preserves every field, source ID, override, payment, stop and cancellation', () async {
    final first = open();
    late String before;
    try {
      final f = DatabaseFixture(first);
      await f.work.run(() => populatePersistenceFixture(f));
      before = await snapshot(first);
    } finally {
      await first.close();
    }
    final reopened = open();
    addTearDown(reopened.close);
    expect(await snapshot(reopened), before);
    final f = DatabaseFixture(reopened);
    final january = await f.expenses.getForMonth(YearMonth(2027, 1));
    expect(january.first.paidOn, LocalDate(2027, 2, 1));
    expect(january.first.dueOn, LocalDate(2027, 1, 31));
    expect(january.first.month, YearMonth(2027, 1));
    expect(january.first.actual, Money.parse('1720'));
    expect(january.first.isOverride, isTrue);
    final satangItems = january.where((row) => row.sourceTemplateId == null);
    expect(
      satangItems.fold(Money.zero, (sum, row) => sum + row.planned).format(),
      '0.30',
    );
    expect(
      (await f.expenses.getForMonth(YearMonth(2027, 2))).single.isCancelled,
      isTrue,
    );
    expect(
      (await f.income.getForMonth(YearMonth(2027, 2))).single.isCancelled,
      isTrue,
    );
    expect(
      (await f.recurring.getTemplates()).first.stoppedFrom,
      YearMonth(2027, 7),
    );
    expect(
      await reopened.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
    );
    await reopened.validateDatabaseSchema(
      options: const ValidationOptions(validateDropped: true),
    );
  });

  test(
    'RG16 version-1 snapshot opens unchanged and matches the current schema',
    () async {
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
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    },
  );

  test(
    'RG16 unknown newer schema is rejected without resetting version or data',
    () async {
      final db = open();
      await DatabaseFixture(db).categories.create('ข้อมูลเดิม');
      await db.close();
      final raw = sqlite3.open('${directory.path}/monthly_payment.sqlite');
      raw.execute('PRAGMA user_version = 2');
      raw.close();
      final unsupported = open();
      try {
        await expectLater(
          DatabaseFixture(unsupported).categories.getAll(),
          throwsA(
            isA<DriftRemoteException>().having(
              rootCause,
              'root cause',
              isA<UnsupportedError>(),
            ),
          ),
        );
      } finally {
        await unsupported.close();
      }
      final check = sqlite3.open('${directory.path}/monthly_payment.sqlite');
      try {
        expect(check.select('PRAGMA user_version').single['user_version'], 2);
        expect(
          check.select('SELECT name FROM categories').single['name'],
          'ข้อมูลเดิม',
        );
      } finally {
        check.close();
      }
    },
  );

  test(
    'RG04 two real connections cannot duplicate or overwrite a source month',
    () async {
      final warn = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      addTearDown(
        () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = warn,
      );
      final first = open();
      final f = DatabaseFixture(first);
      await f.seedCategories();
      final template = await f.recurring.createTemplate(EntryKind.expense);
      final version = await f.recurring.saveVersion(
        f.version(templateId: template),
      );
      final other = open();
      addTearDown(first.close);
      addTearDown(other.close);
      final second = DatabaseFixture(other);
      await second.categories.getAll();
      final record = f.expense(
        templateId: template,
        versionId: version,
        actual: Money.zero,
        override: true,
      );
      final results = await Future.wait<Object>([
        f.expenses
            .save(record)
            .then<Object>((id) => id)
            .catchError((Object error) => error),
        second.expenses
            .save(record)
            .then<Object>((id) => id)
            .catchError((Object error) => error),
      ]);
      expect(results.whereType<int>(), hasLength(1));
      final error = results.whereType<DriftRemoteException>().single;
      expect(error.remoteCause, isA<SqliteException>());
      final stored = (await f.expenses.getForMonth(YearMonth(2027, 1))).single;
      expect(stored.actual, Money.zero);
      expect(stored.isOverride, isTrue);
    },
  );
}
