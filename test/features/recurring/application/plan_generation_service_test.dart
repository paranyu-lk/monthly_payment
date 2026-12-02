import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:monthly_payment/features/recurring/application/recurring_providers.dart';
import 'package:monthly_payment/features/recurring/domain/recurrence_engine.dart';

import '../../../support/database_fixture.dart';
import '../../../support/persistence_fixture.dart';
import '../../../support/recurrence_fixture.dart';

void main() {
  late AppDatabase db;
  late DatabaseFixture f;
  setUp(() {
    db = memoryDatabase();
    f = DatabaseFixture(db);
  });
  tearDown(() => db.close());

  test('AC02 / AC10 / AC11 / AC15 / AC22 jumps to +12 months and backfills all skipped months once', () async {
    await seedRecurrenceFixture(f);
    final first = await generationService(f).ensureThrough(YearMonth(2028, 1));
    expect(first.expensesCreated, 32);
    expect(first.incomeCreated, 13);
    await expectRecurrenceFixture(f);
    final before = await snapshot(db);
    for (final target in [
      YearMonth(2028, 1),
      YearMonth(2027, 3),
      YearMonth(2028, 1),
    ]) {
      final result = await generationService(f).ensureThrough(target);
      expect(result.expensesCreated, 0);
      expect(result.incomeCreated, 0);
      expect(await snapshot(db), before);
    }
  });

  test('RG04 repeated parallel calls on a shared connection all succeed without duplicates', () async {
    await seedRecurrenceFixture(f);
    final calls = await Future.wait([
      for (var i = 0; i < 6; i++)
        generationService(f).ensureThrough(YearMonth(2028, 1)),
    ]);
    expect(calls.fold(0, (sum, r) => sum + r.expensesCreated), 32);
    expect(calls.fold(0, (sum, r) => sum + r.incomeCreated), 13);
    await expectRecurrenceFixture(f);
  });

  test('AC14 / RG01 / RG02 existing paid, actual-zero, override, cancelled and one-off snapshots always win', () async {
    await f.seedCategories();
    final expense = await f.recurring.createTemplate(EntryKind.expense);
    final version = await f.recurring.saveVersion(
      f.version(templateId: expense),
    );
    final salary = await f.recurring.createTemplate(EntryKind.income);
    final salaryVersion = await f.recurring.saveVersion(
      f.version(templateId: salary, kind: EntryKind.income),
    );
    for (var m = 1; m <= 5; m++) {
      await f.expenses.save(
        f.expense(
          templateId: expense,
          versionId: version,
          month: YearMonth(2027, m),
          actual: m == 1 || m == 2 ? Money.zero : null,
          paidOn: m == 1 ? LocalDate(2027, 2, 1) : null,
          override: m == 3,
          cancelled: m == 4,
        ),
      );
      await f.income.save(
        f.incomeRecord(
          templateId: salary,
          versionId: salaryVersion,
          month: YearMonth(2027, m),
          amount: Money.zero,
          override: m == 1,
          cancelled: m == 2,
          receivedOn: m == 3 ? LocalDate(2027, 3, 15) : null,
        ),
      );
    }
    await f.expenses.save(
      f.expense(month: YearMonth(2027, 2), kind: ExpenseKind.fixed),
    );
    await f.income.save(f.incomeRecord(month: YearMonth(2027, 2)));
    final before = await snapshot(db);
    await generationService(f).ensureThrough(YearMonth(2027, 5));
    expect(await snapshot(db), before);
    // Still protect tombstones and past rows after metadata is stopped.
    await f.recurring.setStoppedFrom(expense, YearMonth(2027, 3));
    await f.recurring.setStoppedFrom(salary, YearMonth(2027, 3));
    final stopped = await snapshot(db);
    await generationService(f).ensureThrough(YearMonth(2028, 1));
    expect(await snapshot(db), stopped);
  });

  test('AC10 / AC17 missed installments remain overdue in original months without extending the schedule', () async {
    await seedRecurrenceFixture(f);
    await generationService(f).ensureThrough(YearMonth(2028, 1));
    final before = await snapshot(db);
    final january = (await f.expenses.getForMonth(YearMonth(2027, 1)))
        .singleWhere((e) => e.kind == ExpenseKind.installment);
    final june = (await f.expenses.getForMonth(YearMonth(2027, 6)))
        .singleWhere((e) => e.kind == ExpenseKind.installment);
    expect(isOverdue(january, LocalDate(2028, 1, 1)), isTrue);
    expect(isOverdue(june, LocalDate(2028, 1, 1)), isTrue);
    await generationService(f).ensureThrough(YearMonth(2028, 1));
    expect(await snapshot(db), before);
    expect(
      (await f.expenses.getForMonth(YearMonth(2027, 7)))
          .any((e) => e.kind == ExpenseKind.installment),
      isFalse,
    );
  });

  test(
    'RG04 replacement revision cannot duplicate an existing template/month',
    () async {
      await f.seedCategories();
      final id = await f.recurring.createTemplate(EntryKind.expense);
      final oldVersion = await f.recurring.saveVersion(
        f.version(templateId: id),
      );
      await generationService(f).ensureThrough(YearMonth(2027, 3));
      final original = await f.expenses.getForMonth(YearMonth(2027, 1));
      await f.recurring.saveVersion(
        f.version(id: oldVersion, templateId: id, superseded: true),
      );
      final replacement = await f.recurring.saveVersion(
        PlanVersion(
          templateId: id,
          kind: EntryKind.expense,
          fromMonth: YearMonth(2027, 1),
          name: 'Revised bill',
          amount: Money.parse('8500'),
          expenseKind: ExpenseKind.fixed,
          categoryId: f.root,
        ),
      );
      final result = await generationService(f)
          .ensureThrough(YearMonth(2027, 6));
      expect(result.expensesCreated, 3);
      for (var month = 1; month <= 6; month++) {
        final row = (await f.expenses.getForMonth(YearMonth(2027, month)))
            .single;
        expect(row.sourceVersionId, month <= 3 ? oldVersion : replacement);
        expect(row.planned, Money.parse(month <= 3 ? '1500.25' : '8500'));
      }
      expect(
        (await f.expenses.getForMonth(YearMonth(2027, 1))).single.id,
        original.single.id,
      );
    },
  );

  test('AC27 generation failure after expense writes rolls back salary and all months; retry succeeds', () async {
    await seedRecurrenceFixture(f);
    final before = await snapshot(db);
    await db.customStatement(
      "CREATE TEMP TRIGGER fail_generation BEFORE INSERT ON income_entries BEGIN SELECT RAISE(ABORT, 'Injected generation failure'); END",
    );
    await expectLater(
      generationService(f).ensureThrough(YearMonth(2028, 1)),
      throwsA(isA<SqliteException>()),
    );
    expect(await snapshot(db), before);
    await db.customStatement('DROP TRIGGER fail_generation');
    final retry = await generationService(f).ensureThrough(YearMonth(2028, 1));
    expect(retry.expensesCreated, 32);
    expect(retry.incomeCreated, 13);
    await expectRecurrenceFixture(f);
  });

  test('RG18 provider supplies one shared unit of work and fresh containers do not share generated plans', () async {
    final first = ProviderContainer.test(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    await seedRecurrenceFixture(f);
    final service = first.read(planGenerationServiceProvider);
    expect(first.read(planGenerationServiceProvider), same(service));
    await service.ensureThrough(YearMonth(2028, 1));
    await expectRecurrenceFixture(f);
    final warn = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
      () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = warn,
    );
    final otherDb = memoryDatabase();
    addTearDown(otherDb.close);
    final other = ProviderContainer.test(
      overrides: [databaseProvider.overrideWithValue(otherDb)],
    );
    final empty = await other
        .read(planGenerationServiceProvider)
        .ensureThrough(YearMonth(2028, 1));
    expect(empty.expensesCreated, 0);
    expect(empty.incomeCreated, 0);
    expect(
      await other.read(recurringRepositoryProvider).getTemplates(),
      isEmpty,
    );
  });

  test('FR07 stored revision boundaries, stop and drafts generate only eligible source months', () async {
    await f.seedCategories();
    final id = await f.recurring.createTemplate(EntryKind.expense);
    await f.recurring.createTemplate(
      EntryKind.income,
    ); // Empty draft is valid storage.
    await f.recurring.saveVersion(
      f.version(templateId: id, until: YearMonth(2027, 3)),
    );
    await f.recurring.saveVersion(
      f.version(
        templateId: id,
        from: YearMonth(2027, 4),
        until: YearMonth(2027, 6),
      ),
    );
    await f.recurring.saveVersion(f.version(templateId: id, superseded: true));
    await f.recurring.setStoppedFrom(id, YearMonth(2027, 5));
    expect(
      (await generationService(f).ensureThrough(YearMonth(2026, 12)))
          .expensesCreated,
      0,
    );
    final result = await generationService(f).ensureThrough(YearMonth(2028, 1));
    expect(result.expensesCreated, 3);
    for (var m = 1; m <= 6; m++) {
      expect(
        await f.expenses.getForMonth(YearMonth(2027, m)),
        hasLength([1, 2, 4].contains(m) ? 1 : 0),
      );
    }
  });

  test('RG04 / AC24 independent background SQLite connections serialize generation and survive reopen', () async {
    final warn = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
      () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = warn,
    );
    final directory = Directory.systemTemp.createTempSync(
      'monthly_payment_generation_',
    );
    AppDatabase open() => AppDatabase.open(
      directory: () async => directory,
      temporaryDirectory: () async => Directory.systemTemp,
    );
    final a = open();
    final b = open();
    late String before;
    try {
      final fa = DatabaseFixture(a);
      final fb = DatabaseFixture(b);
      await seedRecurrenceFixture(fa);
      await fb.recurring.getTemplates(); // Both real connections are open.
      expect(
        (await a.customSelect('PRAGMA busy_timeout').getSingle()).read<int>(
          'timeout',
        ),
        5000,
      );
      final results = await Future.wait([
        generationService(fa).ensureThrough(YearMonth(2028, 1)),
        generationService(fb).ensureThrough(YearMonth(2028, 1)),
      ]);
      expect(results.fold(0, (sum, r) => sum + r.expensesCreated), 32);
      expect(results.fold(0, (sum, r) => sum + r.incomeCreated), 13);
      await expectRecurrenceFixture(fb);
      before = await snapshot(a);
    } finally {
      await a.close();
      await b.close();
    }
    final reopened = open();
    try {
      final fixture = DatabaseFixture(reopened);
      final result = await generationService(fixture)
          .ensureThrough(YearMonth(2028, 1));
      expect(result.expensesCreated, 0);
      expect(result.incomeCreated, 0);
      expect(await snapshot(reopened), before);
      await expectRecurrenceFixture(fixture);
      expect(
        await reopened.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    } finally {
      await reopened.close();
      await directory.delete(recursive: true);
    }
  });
}
