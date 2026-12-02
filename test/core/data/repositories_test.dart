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

  setUp(() async {
    db = memoryDatabase();
    f = DatabaseFixture(db);
    await f.seedCategories();
  });
  tearDown(() => db.close());

  test(
    'AC26 categories create/read/rename/delete preserve ownership and ordering',
    () async {
      final rows = await f.categories.getAll();
      expect(rows.map((row) => row.id), [f.root, f.child, f.otherRoot]);
      expect(rows[0].isRoot, isTrue);
      expect(rows[1].isRoot, isFalse);
      expect(rows[1].parentId, f.root);
      await f.categories.rename(f.child, '  อาหารรายเดือน  ');
      expect((await f.categories.getAll())[1].name, 'อาหารรายเดือน');
      await f.categories.delete(f.child);
      await f.categories.delete(f.root);
      expect((await f.categories.getAll()).single.id, f.otherRoot);
    },
  );

  test(
    'AC25 names trim and reject empty values for all storage entry points',
    () async {
      expect(() => f.categories.create('  '), throwsArgumentError);
      await expectLater(
        f.categories.rename(f.root, '\t '),
        throwsArgumentError,
      );
      final template = await f.recurring.createTemplate(EntryKind.income);
      await expectLater(
        f.recurring.saveVersion(
          PlanVersion(
            templateId: template,
            kind: EntryKind.income,
            fromMonth: YearMonth(2027, 1),
            name: '',
            amount: Money.zero,
          ),
        ),
        throwsArgumentError,
      );
      await expectLater(
        f.expenses.save(
          ExpenseRecord(
            month: YearMonth(2027, 1),
            name: '\n',
            kind: ExpenseKind.fixed,
            planned: Money.zero,
            categoryId: f.root,
          ),
        ),
        throwsArgumentError,
      );
      await expectLater(
        f.income.save(
          IncomeRecord(
            month: YearMonth(2027, 1),
            name: ' ',
            amount: Money.zero,
          ),
        ),
        throwsArgumentError,
      );
    },
  );

  test('AC24 expense snapshot round trips every persisted field and nullable values', () async {
    final template = await f.recurring.createTemplate(EntryKind.expense);
    final version = await f.recurring.saveVersion(
      f.version(
        templateId: template,
        expenseKind: ExpenseKind.installment,
        installmentCount: 6,
      ),
    );
    final id = await f.expenses.save(
      f.expense(
        templateId: template,
        versionId: version,
        kind: ExpenseKind.installment,
        planned: Money.parse('2000.10'),
        actual: Money.zero,
        subcategoryId: f.child,
        dueOn: LocalDate(2027, 1, 31),
        paidOn: LocalDate(2027, 2, 1),
        override: true,
        installmentNumber: 1,
        installmentCount: 6,
      ),
    );
    final row = (await f.expenses.getById(id))!;
    expect(row.id, id);
    expect(row.sourceTemplateId, template);
    expect(row.sourceVersionId, version);
    expect(row.month, YearMonth(2027, 1));
    expect(row.name, 'อาหาร');
    expect(row.kind, ExpenseKind.installment);
    expect(row.planned, Money.parse('2000.10'));
    expect(row.actual, Money.zero);
    expect(row.effectiveAmount, Money.zero);
    expect(row.categoryId, f.root);
    expect(row.subcategoryId, f.child);
    expect(row.dueOn, LocalDate(2027, 1, 31));
    expect(row.paidOn, LocalDate(2027, 2, 1));
    expect(row.isPaid, isTrue);
    expect(row.isEstimate, isFalse);
    expect(row.isOverride, isTrue);
    expect(row.isCancelled, isFalse);
    expect(row.installmentNumber, 1);
    expect(row.installmentCount, 6);
    expect(row.notes, 'หมายเหตุ');
    await f.expenses.save(
      f.expense(
        id: id,
        templateId: template,
        versionId: version,
        actual: Money.parse('1720'),
        override: true,
      ),
    );
    final updated = (await f.expenses.getById(id))!;
    expect(updated.actual, Money.parse('1720'));
    expect(updated.effectiveAmount, Money.parse('1720'));
    expect(updated.paidOn, isNull);
    expect(updated.dueOn, isNull);
    expect(updated.subcategoryId, isNull);
    expect(updated.isEstimate, isFalse);
    expect(updated.isPaid, isFalse);
    final oneOff = await f.expenses.save(f.expense());
    final estimate = (await f.expenses.getById(oneOff))!;
    expect(estimate.isEstimate, isTrue);
    expect(estimate.actual, isNull);
    expect(estimate.effectiveAmount, estimate.planned);
    await f.expenses.delete(oneOff);
    expect(await f.expenses.getById(oneOff), isNull);
  });

  test('AC24 income snapshot round trips and updates dates, overrides and cancellations', () async {
    final template = await f.recurring.createTemplate(EntryKind.income);
    final version = await f.recurring.saveVersion(
      f.version(templateId: template, kind: EntryKind.income),
    );
    final id = await f.income.save(
      f.incomeRecord(
        templateId: template,
        versionId: version,
        receivedOn: LocalDate(2027, 1, 25),
        override: true,
      ),
    );
    final row = (await f.income.getById(id))!;
    expect(row.id, id);
    expect(row.sourceTemplateId, template);
    expect(row.sourceVersionId, version);
    expect(row.month, YearMonth(2027, 1));
    expect(row.name, 'เงินเดือน');
    expect(row.amount, Money.parse('30000.10'));
    expect(row.receivedOn, LocalDate(2027, 1, 25));
    expect(row.isOverride, isTrue);
    expect(row.isCancelled, isFalse);
    expect(row.notes, 'รายรับ');
    await f.income.save(
      f.incomeRecord(
        id: id,
        templateId: template,
        versionId: version,
        amount: Money.zero,
        cancelled: true,
      ),
    );
    final updated = (await f.income.getById(id))!;
    expect(updated.receivedOn, isNull);
    expect(updated.amount, Money.zero);
    expect(updated.isOverride, isFalse);
    expect(updated.isCancelled, isTrue);
    expect((await f.income.getForMonth(YearMonth(2027, 1))).single.id, id);
    await f.income.delete(id);
    expect(await f.income.getById(id), isNull);
  });

  test('AC24 template versions round trip all fields, supersession and stopped month', () async {
    final expense = await f.recurring.createTemplate(EntryKind.expense);
    final salary = await f.recurring.createTemplate(EntryKind.income);
    expect((await f.recurring.getTemplate(expense))!.stoppedFrom, isNull);
    expect((await f.recurring.getTemplate(salary))!.kind, EntryKind.income);
    expect(await f.recurring.getTemplate(9999), isNull);
    final id = await f.recurring.saveVersion(
      f.version(templateId: expense, until: YearMonth(2027, 4)),
    );
    await f.recurring.saveVersion(
      f.version(
        templateId: expense,
        from: YearMonth(2027, 4),
        expenseKind: ExpenseKind.installment,
        installmentCount: 6,
      ),
    );
    await f.recurring.saveVersion(
      f.version(templateId: salary, kind: EntryKind.income),
    );
    var versions = await f.recurring.getVersions(expense);
    expect(versions.map((row) => row.fromMonth), [
      YearMonth(2027, 1),
      YearMonth(2027, 4),
    ]);
    final first = versions.first;
    expect(first.id, id);
    expect(first.templateId, expense);
    expect(first.kind, EntryKind.expense);
    expect(first.untilMonth, YearMonth(2027, 4));
    expect(first.amount, Money.parse('1500.25'));
    expect(first.name, 'อาหาร');
    expect(first.expenseKind, ExpenseKind.variable);
    expect(first.categoryId, f.root);
    expect(first.subcategoryId, f.child);
    expect(first.dueDay, 31);
    expect(first.isSuperseded, isFalse);
    expect(first.notes, 'ต้นแบบ');
    expect(versions.last.installmentCount, 6);
    await f.recurring.saveVersion(
      f.version(
        id: id,
        templateId: expense,
        until: YearMonth(2027, 4),
        superseded: true,
      ),
    );
    versions = await f.recurring.getVersions(expense);
    expect(versions.first.isSuperseded, isTrue);
    final income = (await f.recurring.getVersions(salary)).single;
    expect(income.expenseKind, isNull);
    expect(income.categoryId, isNull);
    expect(income.subcategoryId, isNull);
    expect(income.dueDay, isNull);
    expect(income.untilMonth, isNull);
    await f.recurring.setStoppedFrom(expense, YearMonth(2027, 7));
    expect(
      (await f.recurring.getTemplate(expense))!.stoppedFrom,
      YearMonth(2027, 7),
    );
    expect((await f.recurring.getTemplates()).map((row) => row.id), [
      expense,
      salary,
    ]);
    await f.recurring.setStoppedFrom(expense, null);
    expect((await f.recurring.getTemplate(expense))!.stoppedFrom, isNull);
  });

  test(
    'AC27 updating or deleting missing IDs fails instead of claiming success',
    () async {
      await expectLater(f.categories.rename(9999, 'name'), throwsStateError);
      await expectLater(f.categories.delete(9999), throwsStateError);
      await expectLater(
        f.recurring.setStoppedFrom(9999, null),
        throwsStateError,
      );
      await expectLater(
        f.recurring.saveVersion(f.version(id: 9999, templateId: 9999)),
        throwsStateError,
      );
      await expectLater(f.expenses.save(f.expense(id: 9999)), throwsStateError);
      await expectLater(f.expenses.delete(9999), throwsStateError);
      await expectLater(
        f.income.save(f.incomeRecord(id: 9999)),
        throwsStateError,
      );
      await expectLater(f.income.delete(9999), throwsStateError);
    },
  );

  test(
    'RG18 monthly queries isolate months and retain tombstone rows',
    () async {
      await f.expenses.save(f.expense());
      await f.expenses.save(f.expense(month: YearMonth(2027, 2)));
      await f.income.save(f.incomeRecord());
      await f.income.save(f.incomeRecord(month: YearMonth(2027, 2)));
      expect(await f.expenses.getForMonth(YearMonth(2027, 3)), isEmpty);
      expect(await f.income.getForMonth(YearMonth(2027, 3)), isEmpty);
      expect((await f.expenses.getForMonth(YearMonth(2027, 1))), hasLength(1));
      expect((await f.income.getForMonth(YearMonth(2027, 1))), hasLength(1));
    },
  );

  test('AC27 unit of work commits related repositories together and returns result', () async {
    final result = await f.work.run(() async {
      final expense = await f.expenses.save(
        f.expense(actual: Money.zero, paidOn: LocalDate(2027, 2, 1)),
      );
      final income = await f.income.save(f.incomeRecord(amount: Money.zero));
      await f.categories.rename(f.root, 'อาหารใหม่');
      return (expense, income);
    });
    expect((await f.expenses.getById(result.$1))!.isPaid, isTrue);
    expect((await f.income.getById(result.$2))!.amount, Money.zero);
    expect((await f.categories.getAll()).first.name, 'อาหารใหม่');
  });

  test(
    'AC27 failure after payment write rolls back all related changes',
    () async {
      final id = await f.expenses.save(f.expense());
      await expectLater(
        f.work.run(() async {
          await f.expenses.save(
            f.expense(
              id: id,
              actual: Money.parse('1720'),
              paidOn: LocalDate(2027, 2, 1),
              override: true,
            ),
          );
          await f.income.save(f.incomeRecord());
          await f.categories.rename(f.root, 'เปลี่ยนแล้ว');
          // Deliberate late FK failure after earlier writes succeeded in transaction.
          await f.expenses.save(f.expense(categoryId: 9999));
        }),
        throwsA(isA<SqliteException>()),
      );
      final row = (await f.expenses.getById(id))!;
      expect(row.actual, isNull);
      expect(row.paidOn, isNull);
      expect(row.isOverride, isFalse);
      expect(await f.income.getForMonth(YearMonth(2027, 1)), isEmpty);
      expect((await f.categories.getAll()).first.name, 'อาหาร');
      // A subsequent write must still succeed after rollback.
      await f.expenses.save(
        f.expense(id: id, actual: Money.zero, paidOn: LocalDate(2027, 2, 1)),
      );
      expect((await f.expenses.getById(id))!.actual, Money.zero);
    },
  );

  test(
    'AC27 category and monthly streams emit committed snapshots only',
    () async {
      final categoryEvents = <List<String>>[];
      final expenseEvents = <List<int?>>[];
      final incomeEvents = <List<int?>>[];
      final categorySub = f.categories.watchAll().listen(
        (rows) => categoryEvents.add(rows.map((row) => row.name).toList()),
      );
      final expenseSub = f.expenses
          .watchForMonth(YearMonth(2027, 1))
          .listen(
            (rows) => expenseEvents.add(
              rows.map((row) => row.actual?.satang).toList(),
            ),
          );
      final incomeSub = f.income
          .watchForMonth(YearMonth(2027, 1))
          .listen(
            (rows) =>
                incomeEvents.add(rows.map((row) => row.amount.satang).toList()),
          );
      addTearDown(categorySub.cancel);
      addTearDown(expenseSub.cancel);
      addTearDown(incomeSub.cancel);
      // Await real query emissions instead of fixed wall-clock delays.
      await f.categories.watchAll().first;
      await f.expenses.watchForMonth(YearMonth(2027, 1)).first;
      await f.income.watchForMonth(YearMonth(2027, 1)).first;
      final committed = f.expenses
          .watchForMonth(YearMonth(2027, 1))
          .firstWhere((rows) => rows.isNotEmpty);
      await f.work.run(() async {
        await f.expenses.save(f.expense(actual: Money.zero));
        await f.income.save(f.incomeRecord(amount: Money.zero));
        await f.categories.rename(f.root, 'เปลี่ยนชื่อ');
      });
      await committed;
      await f.categories.watchAll().firstWhere(
        (rows) => rows.first.name == 'เปลี่ยนชื่อ',
      );
      await f.income
          .watchForMonth(YearMonth(2027, 1))
          .firstWhere((rows) => rows.isNotEmpty);
      expect(expenseEvents.last, [0]);
      expect(incomeEvents.last, [0]);
      expect(categoryEvents.last.first, 'เปลี่ยนชื่อ');
      await expectLater(
        f.work.run(() async {
          await f.expenses.save(f.expense());
          throw StateError('Injected write failure');
        }),
        throwsStateError,
      );
      expect((await f.expenses.getForMonth(YearMonth(2027, 1))), hasLength(1));
      expect(expenseEvents.every((rows) => rows.length <= 1), isTrue);
    },
  );
}
