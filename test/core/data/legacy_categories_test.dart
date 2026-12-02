import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/legacy_categories.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/database_fixture.dart';
import '../../support/legacy_fixture.dart';

void main() {
  late Directory directory;
  AppDatabase open() => AppDatabase.open(
    directory: () async => directory,
    temporaryDirectory: () async => Directory.systemTemp,
  );
  setUp(
    () => directory = Directory.systemTemp.createTempSync('worksheet_handoff_'),
  );
  tearDown(() => directory.delete(recursive: true));
  test('WS-AC21 copy categories with original IDs/Unicode and preserve all legacy data/schema', () async {
    await createLegacyFixture(directory);
    final before = await legacySnapshot(directory);
    final db = open();
    try {
      final f = DatabaseFixture(db);
      final rows = await f.categories.getAll();
      expect(rows.map((r) => r.id), [10, 20, 30]);
      expect(rows.first.name, 'มื้อหลัก 🍜');
      expect(rows.first.parentId, 20);
      expect(rows[1].name, 'อาหาร');
      expect(await f.income.getAll(), isEmpty);
      expect(await f.expenses.getAll(), isEmpty);
      // A legacy template/payment reference must not block new worksheet deletion.
      await f.categories.delete(30);
      await f.categories.rename(20, 'User edit');
      await f.categories.delete(10);
      await f.categories.delete(20);
      expect(await f.categories.getAll(), isEmpty);
    } finally {
      await db.close();
    }
    expect(await legacySnapshot(directory), before);
    final again = open();
    try {
      expect(await DatabaseFixture(again).categories.getAll(), isEmpty);
    } finally {
      await again.close();
    }
    expect(await legacySnapshot(directory), before);
  });
  test('WS-AC22 absent/empty old file yields empty sheet and never reimports later', () async {
    final db = open();
    await db.ready();
    await db.close();
    await createLegacyFixture(directory);
    final reopened = open();
    try {
      expect(await DatabaseFixture(reopened).categories.getAll(), isEmpty);
    } finally {
      await reopened.close();
    }
    final empty = Directory.systemTemp.createTempSync(
      'worksheet_empty_legacy_',
    );
    addTearDown(() => empty.delete(recursive: true));
    await createLegacyFixture(empty, empty: true);
    expect(
      await readLegacyCategories('${empty.path}/monthly_payment.sqlite'),
      isEmpty,
    );
  });
  test('WS-RG10 failure after first imported root rolls back all categories/marker; retry succeeds once', () async {
    var calls = 0;
    final db = memoryDatabase(
      legacyCategories: () async {
        calls++;
        return const [
          CategoryRecord(id: 20, name: 'Root'),
          CategoryRecord(id: 10, name: 'Child', parentId: 20),
        ];
      },
    );
    addTearDown(db.close);
    await db.customStatement(
      "CREATE TEMP TRIGGER fail_handoff BEFORE INSERT ON categories WHEN NEW.id=10 BEGIN SELECT RAISE(ABORT,'Injected failure'); END",
    );
    await expectLater(db.ready(), throwsA(isA<SqliteException>()));
    expect(await db.customSelect('SELECT * FROM categories').get(), isEmpty);
    expect(
      await db.customSelect('SELECT * FROM worksheet_initialization').get(),
      isEmpty,
    );
    await db.customStatement('DROP TRIGGER fail_handoff');
    await Future.wait([db.ready(), db.ready()]);
    expect(calls, 2);
    expect(await DatabaseFixture(db).categories.getAll(), hasLength(2));
    await db.ready();
    expect(calls, 2);
  });
  test('WS-AC22 populated destination without marker never overwrites edits or rereads legacy', () async {
    for (final table in ['categories', 'income_items', 'expense_items']) {
      final db = memoryDatabase(
        legacyCategories: () async => throw StateError('Must not read legacy'),
      );
      try {
        if (table == 'categories' || table == 'expense_items') {
          await db.customStatement(
            "INSERT INTO categories(name) VALUES('Existing')",
          );
        }
        if (table == 'income_items') {
          await db.customStatement(
            "INSERT INTO income_items(name,amount_satang) VALUES('Existing income',100)",
          );
        }
        if (table == 'expense_items') {
          await db.customStatement(
            "INSERT INTO expense_items(name,amount_satang,type,category_id) VALUES('Existing expense',100,'regular',1)",
          );
        }
        await db.ready();
        expect(
          await db.customSelect('SELECT * FROM worksheet_initialization').get(),
          hasLength(1),
        );
      } finally {
        await db.close();
      }
    }
  });
  test('WS-RG15 invalid legacy category identifiers/trees cannot partially initialize a sheet', () async {
    for (final rows in [
      const [CategoryRecord(id: 0, name: 'x')],
      const [CategoryRecord(id: 1, name: ' ')],
      const [
        CategoryRecord(id: 1, name: 'x'),
        CategoryRecord(id: 1, name: 'dup'),
      ],
      const [CategoryRecord(id: 2, name: 'orphan', parentId: 1)],
      const [
        CategoryRecord(id: 1, name: 'root'),
        CategoryRecord(id: 2, name: 'child', parentId: 1),
        CategoryRecord(id: 3, name: 'third', parentId: 2),
      ],
    ]) {
      final db = memoryDatabase(legacyCategories: () async => rows);
      try {
        await expectLater(db.ready(), throwsStateError);
        expect(
          await db.customSelect('SELECT * FROM categories').get(),
          isEmpty,
        );
      } finally {
        await db.close();
      }
    }
  });
  test('WS-RG15 unsupported/corrupt legacy storage fails without touching either store and can retry', () async {
    final path = '${directory.path}/monthly_payment.sqlite';
    await createLegacyFixture(directory);
    var raw = sqlite3.open(path);
    raw.execute('PRAGMA user_version=2');
    raw.close();
    final bytes = File(path).readAsBytesSync();
    final db = open();
    try {
      await expectLater(db.ready(), throwsA(anything));
      expect(File(path).readAsBytesSync(), bytes);
      raw = sqlite3.open(path);
      raw.execute('PRAGMA user_version=1');
      raw.close();
      await db.ready();
      expect(await DatabaseFixture(db).categories.getAll(), hasLength(3));
    } finally {
      await db.close();
    }
    final broken = File('${directory.path}/broken.sqlite')
      ..writeAsStringSync('not a database');
    await expectLater(
      readLegacyCategories(broken.path),
      throwsA(isA<SqliteException>()),
    );
    expect(broken.readAsStringSync(), 'not a database');
    await expectLater(
      readLegacyCategories(directory.path),
      throwsA(isA<FileSystemException>()),
    );
  });
  test(
    'WS-RG15 wrong schema or foreign-key corruption is rejected read-only',
    () async {
      final wrong = '${directory.path}/wrong.sqlite';
      final a = sqlite3.open(wrong);
      a.execute('PRAGMA user_version=1');
      a.close();
      await expectLater(readLegacyCategories(wrong), throwsStateError);
      await createLegacyFixture(directory);
      final raw = sqlite3.open('${directory.path}/monthly_payment.sqlite');
      raw.execute('DROP TRIGGER category_parent_immutable');
      raw.execute('UPDATE categories SET parent_id=999 WHERE id=10');
      raw.close();
      await expectLater(
        readLegacyCategories('${directory.path}/monthly_payment.sqlite'),
        throwsStateError,
      );
    },
  );
  test('WS-RG10 two background connections initialize/import once without duplicate categories', () async {
    final warn = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
      () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = warn,
    );
    await createLegacyFixture(directory);
    final first = open();
    await first.customSelect('SELECT 1').get();
    final second = open();
    await second.customSelect('SELECT 1').get();
    try {
      await Future.wait([first.ready(), second.ready()]);
      expect(await DatabaseFixture(second).categories.getAll(), hasLength(3));
    } finally {
      await first.close();
      await second.close();
    }
  });
}
