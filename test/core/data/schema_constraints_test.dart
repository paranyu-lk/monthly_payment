import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DatabaseFixture f;
  final constraint = throwsA(isA<SqliteException>());

  Future<void> reject(String sql, [List<Object?> args = const []]) =>
      expectLater(db.customStatement(sql, args), constraint);

  setUp(() async {
    db = memoryDatabase();
    f = DatabaseFixture(db);
    await f.seedCategories();
  });
  tearDown(() => db.close());

  test('RG18 foreign keys are enabled for every opened connection', () async {
    expect(
      (await db.customSelect('PRAGMA foreign_keys').getSingle()).read<int>(
        'foreign_keys',
      ),
      1,
    );
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test(
    'AC25 SQLite blocks third level, orphan, self parent and ownership updates',
    () async {
      await expectLater(
        f.categories.create('third', parentId: f.child),
        constraint,
      );
      await expectLater(
        f.categories.create('orphan', parentId: 9999),
        constraint,
      );
      await reject(
        "INSERT INTO categories(id,name,parent_id) VALUES (9999,'self',9999)",
      );
      await reject('UPDATE categories SET parent_id = ? WHERE id = ?', [
        f.otherRoot,
        f.child,
      ]);
      await reject('UPDATE categories SET parent_id = ? WHERE id = ?', [
        f.otherRoot,
        f.root,
      ]);
      await reject("INSERT INTO categories(name) VALUES ('   ')");
      expect((await f.categories.getAll())[1].parentId, f.root);
    },
  );

  test(
    'AC04 / AC25 root required and optional child must belong to that root',
    () async {
      final id = await f.expenses.save(f.expense());
      expect((await f.expenses.getById(id))!.subcategoryId, isNull);
      await f.expenses.save(f.expense(subcategoryId: f.child));
      await expectLater(
        f.expenses.save(f.expense(categoryId: f.child)),
        constraint,
      );
      await expectLater(
        f.expenses.save(
          f.expense(categoryId: f.otherRoot, subcategoryId: f.child),
        ),
        constraint,
      );
      await expectLater(
        f.expenses.save(f.expense(subcategoryId: f.root)),
        constraint,
      );
      await expectLater(
        f.expenses.save(f.expense(subcategoryId: 9999)),
        constraint,
      );
      await reject('UPDATE expense_entries SET category_id = ? WHERE id = ?', [
        f.child,
        id,
      ]);
      final template = await f.recurring.createTemplate(EntryKind.expense);
      final version = await f.recurring.saveVersion(
        f.version(templateId: template),
      );
      await reject('UPDATE plan_versions SET category_id = ? WHERE id = ?', [
        f.child,
        version,
      ]);
      await reject('UPDATE plan_versions SET category_id = ? WHERE id = ?', [
        f.otherRoot,
        version,
      ]);
      await reject(
        "INSERT INTO plan_versions(template_id,kind,from_month,name,amount_satang,expense_kind,category_id) VALUES (?,'expense','2028-01','x',0,'fixed',?)",
        [template, f.child],
      );
    },
  );

  test('AC23 / AC25 all monetary columns reject negative, fractional and missing values', () async {
    for (final value in [-1, 0.1, 'invalid', null]) {
      await reject(
        "INSERT INTO income_entries(month,name,amount_satang) VALUES ('2027-01','x',?)",
        [value],
      );
      await reject(
        "INSERT INTO expense_entries(month,name,expense_kind,planned_satang,category_id) VALUES ('2027-01','x','fixed',?,?)",
        [value, f.root],
      );
    }
    final id = await f.expenses.save(f.expense());
    for (final value in [-1, 0.1, 'invalid']) {
      await reject(
        'UPDATE expense_entries SET actual_satang = ? WHERE id = ?',
        [value, id],
      );
    }
    await db.customStatement(
      'UPDATE expense_entries SET actual_satang = 0 WHERE id = ?',
      [id],
    );
    expect((await f.expenses.getById(id))!.actual, Money.zero);
    final template = await f.recurring.createTemplate(EntryKind.income);
    final version = await f.recurring.saveVersion(
      f.version(templateId: template, kind: EntryKind.income),
    );
    for (final value in [-1, 0.1, 'invalid', null]) {
      await reject('UPDATE plan_versions SET amount_satang = ? WHERE id = ?', [
        value,
        version,
      ]);
    }
  });

  test('RG08 SQLite rejects malformed months and dates instead of normalizing', () async {
    for (final month in [
      '2027-1',
      '2027-00',
      '2027-13',
      '0000-01',
      '10000-01',
      'not-a-month',
    ]) {
      await reject(
        "INSERT INTO income_entries(month,name,amount_satang) VALUES (?,'x',0)",
        [month],
      );
    }
    final id = await f.expenses.save(f.expense());
    for (final date in [
      '2027-02-29',
      '2027-01-32',
      '2027-00-01',
      '0000-01-01',
      '2027-01-01T00:00:00Z',
      'invalid',
    ]) {
      await reject(
        'UPDATE expense_entries SET actual_satang=0, paid_on=? WHERE id=?',
        [date, id],
      );
    }
    await reject('UPDATE expense_entries SET due_on=? WHERE id=?', [
      '2027-02-01',
      id,
    ]);
    await db.customStatement(
      'UPDATE expense_entries SET due_on=?,actual_satang=0,paid_on=? WHERE id=?',
      ['2027-01-31', '2028-02-29', id],
    );
    expect((await f.expenses.getById(id))!.paidOn, LocalDate(2028, 2, 29));
    await expectLater(
      f.income.save(f.incomeRecord(receivedOn: LocalDate(2027, 2, 1))),
      constraint,
    );
    final template = await f.recurring.createTemplate(EntryKind.expense);
    final version = await f.recurring.saveVersion(
      f.version(templateId: template),
    );
    await reject('UPDATE plan_templates SET stopped_from=? WHERE id=?', [
      '2027-13',
      template,
    ]);
    await reject('UPDATE plan_versions SET from_month=? WHERE id=?', [
      '2027-00',
      version,
    ]);
    await reject('UPDATE plan_versions SET until_month=? WHERE id=?', [
      'invalid',
      version,
    ]);
    await reject('UPDATE plan_versions SET until_month=from_month WHERE id=?', [
      version,
    ]);
  });

  test(
    'AC27 paid state requires actual amount and forbids paid cancellation',
    () async {
      await expectLater(
        f.expenses.save(f.expense(paidOn: LocalDate(2027, 2, 1))),
        constraint,
      );
      final template = await f.recurring.createTemplate(EntryKind.expense);
      final version = await f.recurring.saveVersion(
        f.version(templateId: template),
      );
      await expectLater(
        f.expenses.save(
          f.expense(
            templateId: template,
            versionId: version,
            actual: Money.zero,
            paidOn: LocalDate(2027, 2, 1),
            cancelled: true,
          ),
        ),
        constraint,
      );
      await expectLater(
        f.expenses.save(f.expense(cancelled: true)),
        constraint,
      );
      await expectLater(
        f.income.save(f.incomeRecord(cancelled: true)),
        constraint,
      );
      final id = await f.expenses.save(
        f.expense(actual: Money.zero, paidOn: LocalDate(2027, 2, 1)),
      );
      await reject('UPDATE expense_entries SET actual_satang=NULL WHERE id=?', [
        id,
      ]);
      expect((await f.expenses.getById(id))!.isPaid, isTrue);
    },
  );

  test(
    'AC10 / RG04 unique source/month spans revisions; one-offs can coexist',
    () async {
      for (final kind in EntryKind.values) {
        final template = await f.recurring.createTemplate(kind);
        final first = await f.recurring.saveVersion(
          f.version(
            templateId: template,
            kind: kind,
            until: YearMonth(2027, 2),
          ),
        );
        final second = await f.recurring.saveVersion(
          f.version(templateId: template, kind: kind, from: YearMonth(2027, 2)),
        );
        if (kind == EntryKind.expense) {
          await f.expenses.save(
            f.expense(templateId: template, versionId: first),
          );
          await expectLater(
            f.expenses.save(f.expense(templateId: template, versionId: second)),
            constraint,
          );
          await f.expenses.save(f.expense());
          await f.expenses.save(f.expense());
          expect(
            await f.expenses.getForMonth(YearMonth(2027, 1)),
            hasLength(3),
          );
        } else {
          await f.income.save(
            f.incomeRecord(templateId: template, versionId: first),
          );
          await expectLater(
            f.income.save(
              f.incomeRecord(templateId: template, versionId: second),
            ),
            constraint,
          );
          await f.income.save(f.incomeRecord());
          await f.income.save(f.incomeRecord());
          expect(await f.income.getForMonth(YearMonth(2027, 1)), hasLength(3));
        }
      }
    },
  );

  test(
    'RG04 source version must belong to the same template and entry kind',
    () async {
      final expenseTemplate = await f.recurring.createTemplate(
        EntryKind.expense,
      );
      final salaryTemplate = await f.recurring.createTemplate(EntryKind.income);
      final expenseVersion = await f.recurring.saveVersion(
        f.version(templateId: expenseTemplate),
      );
      final salaryVersion = await f.recurring.saveVersion(
        f.version(templateId: salaryTemplate, kind: EntryKind.income),
      );
      await expectLater(
        f.expenses.save(
          f.expense(templateId: expenseTemplate, versionId: salaryVersion),
        ),
        constraint,
      );
      await expectLater(
        f.expenses.save(
          f.expense(templateId: salaryTemplate, versionId: salaryVersion),
        ),
        constraint,
      );
      await expectLater(
        f.income.save(
          f.incomeRecord(templateId: salaryTemplate, versionId: expenseVersion),
        ),
        constraint,
      );
      await expectLater(
        f.income.save(
          f.incomeRecord(
            templateId: expenseTemplate,
            versionId: expenseVersion,
          ),
        ),
        constraint,
      );
      await expectLater(
        f.expenses.save(f.expense(templateId: expenseTemplate)),
        constraint,
      );
      await expectLater(
        f.expenses.save(f.expense(versionId: expenseVersion)),
        constraint,
      );
      await expectLater(
        f.income.save(f.incomeRecord(templateId: salaryTemplate)),
        constraint,
      );
      await expectLater(
        f.recurring.saveVersion(f.version(templateId: salaryTemplate)),
        constraint,
      );
    },
  );

  test(
    'RG02 active version intervals cannot overlap on insert or update',
    () async {
      final template = await f.recurring.createTemplate(EntryKind.expense);
      await f.recurring.saveVersion(
        f.version(templateId: template, until: YearMonth(2027, 4)),
      );
      await expectLater(
        f.recurring.saveVersion(
          f.version(templateId: template, from: YearMonth(2027, 3)),
        ),
        constraint,
      );
      final next = await f.recurring.saveVersion(
        f.version(templateId: template, from: YearMonth(2027, 4)),
      );
      await expectLater(
        f.recurring.saveVersion(
          f.version(id: next, templateId: template, from: YearMonth(2027, 3)),
        ),
        constraint,
      );
      await f.recurring.saveVersion(
        f.version(templateId: template, superseded: true),
      );
      expect(await f.recurring.getVersions(template), hasLength(3));
    },
  );

  test('RG02 insert overlap guard checks every existing version regardless of row ID', () async {
    final template = await f.recurring.createTemplate(EntryKind.expense);
    await db.customStatement(
      "INSERT INTO plan_versions(id,template_id,kind,from_month,name,amount_satang,expense_kind,category_id) VALUES (-1,?,'expense','2027-01','existing',0,'fixed',?)",
      [template, f.root],
    );
    await expectLater(
      f.recurring.saveVersion(f.version(templateId: template)),
      constraint,
    );
  });

  test('AC25 installment counts and ordinals require positive integers and a source', () async {
    final template = await f.recurring.createTemplate(EntryKind.expense);
    for (final count in [null, 0, -1]) {
      await expectLater(
        f.recurring.saveVersion(
          f.version(
            templateId: template,
            expenseKind: ExpenseKind.installment,
            installmentCount: count,
          ),
        ),
        constraint,
      );
    }
    final version = await f.recurring.saveVersion(
      f.version(
        templateId: template,
        expenseKind: ExpenseKind.installment,
        installmentCount: 6,
      ),
    );
    await reject('UPDATE plan_versions SET installment_count=1.5 WHERE id=?', [
      version,
    ]);
    for (final pair in [(0, 6), (7, 6), (1, 0)]) {
      await expectLater(
        f.expenses.save(
          f.expense(
            templateId: template,
            versionId: version,
            kind: ExpenseKind.installment,
            installmentNumber: pair.$1,
            installmentCount: pair.$2,
          ),
        ),
        constraint,
      );
    }
    await expectLater(
      f.expenses.save(
        f.expense(
          kind: ExpenseKind.installment,
          installmentNumber: 1,
          installmentCount: 6,
        ),
      ),
      constraint,
    );
    await expectLater(
      f.expenses.save(f.expense(installmentNumber: 1, installmentCount: 6)),
      constraint,
    );
    final id = await f.expenses.save(
      f.expense(
        templateId: template,
        versionId: version,
        kind: ExpenseKind.installment,
        installmentNumber: 1,
        installmentCount: 6,
      ),
    );
    await reject(
      'UPDATE expense_entries SET installment_number=1.5 WHERE id=?',
      [id],
    );
  });

  test('RG19 income versions reject installment metadata despite nullable expense kind', () async {
    final template = await f.recurring.createTemplate(EntryKind.income);
    await expectLater(
      f.recurring.saveVersion(
        f.version(
          templateId: template,
          kind: EntryKind.income,
          installmentCount: 5,
        ),
      ),
      constraint,
    );
  });

  test('AC26 foreign keys protect financial history from category/template/version deletion', () async {
    final template = await f.recurring.createTemplate(EntryKind.expense);
    final version = await f.recurring.saveVersion(
      f.version(templateId: template),
    );
    final id = await f.expenses.save(
      f.expense(
        templateId: template,
        versionId: version,
        subcategoryId: f.child,
        actual: Money.parse('1720'),
        paidOn: LocalDate(2027, 2, 1),
      ),
    );
    await expectLater(
      f.categories.delete(f.root),
      throwsA(isA<CategoryInUse>()),
    );
    await expectLater(
      f.categories.delete(f.child),
      throwsA(isA<CategoryInUse>()),
    );
    await reject('DELETE FROM categories WHERE id=?', [f.root]);
    await reject('DELETE FROM categories WHERE id=?', [f.child]);
    await reject('DELETE FROM plan_templates WHERE id=?', [template]);
    await reject('DELETE FROM plan_versions WHERE id=?', [version]);
    await f.categories.rename(f.root, 'ชื่อใหม่');
    expect((await f.expenses.getById(id))!.actual, Money.parse('1720'));
    expect((await f.expenses.getById(id))!.isPaid, isTrue);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test(
    'SQLite enum, boolean and due-day checks reject invalid raw writes',
    () async {
      final id = await f.expenses.save(f.expense());
      await reject(
        "UPDATE expense_entries SET expense_kind='unknown' WHERE id=?",
        [id],
      );
      await reject('UPDATE expense_entries SET is_override=2 WHERE id=?', [id]);
      await reject('UPDATE expense_entries SET is_cancelled=2 WHERE id=?', [
        id,
      ]);
      await reject("INSERT INTO plan_templates(kind) VALUES ('unknown')");
      final template = await f.recurring.createTemplate(EntryKind.expense);
      final version = await f.recurring.saveVersion(
        f.version(templateId: template),
      );
      for (final day in [0, 32, 1.5]) {
        await reject('UPDATE plan_versions SET due_day=? WHERE id=?', [
          day,
          version,
        ]);
      }
    },
  );
}
