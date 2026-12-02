import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/application/clock_provider.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:monthly_payment/features/recurring/application/scoped_change_service.dart';
import 'package:monthly_payment/features/recurring/application/recurring_providers.dart';
import 'package:monthly_payment/features/recurring/domain/scoped_change.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../../support/database_fixture.dart';
import '../../../support/persistence_fixture.dart';
import '../../../support/recurrence_fixture.dart';
import '../../../support/scoped_fixture.dart';

void main() {
  late AppDatabase db;
  late DatabaseFixture f;
  setUp(() {
    db = memoryDatabase();
    f = DatabaseFixture(db);
  });
  tearDown(() => db.close());
  final april = YearMonth(2027, 4);
  final december = YearMonth(2027, 12);
  Future<Map<String, Object?>> stored(String table, int id) async =>
      (await db.customSelect('SELECT * FROM $table WHERE id=$id').getSingle())
          .data;

  for (final kind in EntryKind.values) {
    test(
      'AC12 ${kind.name} monthly edit affects only March, records override and leaves revisions unchanged',
      () async {
        final s = await ScopedFixture.seed(f, kind: kind);
        final versionsBefore =
            (await db.customSelect('SELECT * FROM plan_versions').get())
                .map((r) => r.data)
                .toList();
        final before = await snapshot(db);
        final march = YearMonth(2027, 3);
        final preview = await s.service.preview(
          RecurringChange.month(
            templateId: s.templateId,
            month: march,
            edit: s.edit(
              actual: kind == EntryKind.expense ? Money.zero : null,
              due: kind == EntryKind.expense ? LocalDate(2027, 3, 15) : null,
              received: kind == EntryKind.income
                  ? LocalDate(2027, 3, 15)
                  : null,
            ),
          ),
          through: december,
        );
        expect(await snapshot(db), before); // Preview is read-only.
        expect(preview.impact.change.month, march);
        expect(preview.impact.change.scope, ChangeScope.monthOnly);
        await s.service.apply(preview);
        expect(
          (await db.customSelect('SELECT * FROM plan_versions').get())
              .map((r) => r.data)
              .toList(),
          versionsBefore,
        );
        if (kind == EntryKind.expense) {
          expect((await s.expense(3)).actual, Money.zero);
          expect((await s.expense(3)).dueOn, LocalDate(2027, 3, 15));
          expect((await s.expense(3)).isOverride, isTrue);
          expect((await s.expense(2)).planned, Money.parse('1500'));
          expect((await s.expense(4)).planned, Money.parse('1500'));
        } else {
          expect((await s.income(3)).amount, Money.parse('1700'));
          expect((await s.income(3)).receivedOn, LocalDate(2027, 3, 15));
          expect((await s.income(3)).isOverride, isTrue);
          expect((await s.income(2)).amount, Money.parse('1500'));
          expect((await s.income(4)).amount, Money.parse('1500'));
        }
        final after = await snapshot(db);
        await generationService(f).ensureThrough(december);
        expect(await snapshot(db), after);
      },
    );

    test(
      'AC13 / RG02 ${kind.name} future already materialized follows revised terms, with earlier months unchanged',
      () async {
        final s = await ScopedFixture.seed(f, kind: kind);
        final table = kind == EntryKind.expense
            ? 'expense_entries'
            : 'income_entries';
        final before =
            (await db
                    .customSelect("SELECT * FROM $table WHERE month<'2027-04'")
                    .get())
                .map((r) => r.data)
                .toList();
        final preview = await s.service.preview(
          RecurringChange.revise(
            templateId: s.templateId,
            month: april,
            revision: s.revision(april),
          ),
          through: december,
        );
        expect(
          preview.impact.retainedExpenses.length +
              preview.impact.retainedIncome.length,
          3,
        );
        expect(
          preview.impact.expenseSaves.length +
              preview.impact.incomeSaves.length,
          9,
        );
        await s.service.apply(preview);
        expect(
          (await db
                  .customSelect("SELECT * FROM $table WHERE month<'2027-04'")
                  .get())
              .map((r) => r.data)
              .toList(),
          before,
        );
        final version = (await f.recurring.getVersions(s.templateId)).last;
        expect(version.fromMonth, april);
        expect(
          (await f.recurring.getVersions(s.templateId)).first.untilMonth,
          april,
        );
        for (var month = 4; month <= 12; month++) {
          if (kind == EntryKind.expense) {
            final row = await s.expense(month);
            expect(row.planned, Money.parse('8500'));
            expect(row.sourceVersionId, version.id);
            expect(row.categoryId, f.otherRoot);
            expect(row.subcategoryId, isNull);
            expect(row.name, 'Revised ใหม่');
            expect(row.notes, 'Revised notes');
            expect(row.dueOn, LocalDate(2027, month, 29));
          } else {
            expect((await s.income(month)).amount, Money.parse('8500'));
            expect((await s.income(month)).sourceVersionId, version.id);
          }
        }
        final after = await snapshot(db);
        await generationService(f).ensureThrough(december);
        expect(await snapshot(db), after);
      },
    );

    test(
      'RG05 ${kind.name} April 8500 replaces a scheduled June 9000 revision after preview',
      () async {
        final s = await ScopedFixture.seed(f, kind: kind);
        final june = YearMonth(2027, 6);
        await s.service.apply(
          await s.service.preview(
            RecurringChange.revise(
              templateId: s.templateId,
              month: june,
              revision: s.revision(june, amount: '9000'),
            ),
            through: december,
          ),
        );
        final juneId = (await f.recurring.getVersions(s.templateId)).last.id;
        final before = await snapshot(db);
        final preview = await s.service.preview(
          RecurringChange.revise(
            templateId: s.templateId,
            month: april,
            revision: s.revision(april),
          ),
          through: december,
        );
        expect(await snapshot(db), before);
        expect(
          preview.impact.versionUpdates
              .singleWhere((v) => v.id == juneId)
              .isSuperseded,
          isTrue,
        );
        await s.service.apply(preview);
        final versions = await f.recurring.getVersions(s.templateId);
        expect(
          versions.singleWhere((v) => v.id == juneId).isSuperseded,
          isTrue,
        );
        expect(versions.where((v) => !v.isSuperseded), hasLength(2));
        expect(
          kind == EntryKind.expense
              ? (await s.expense(6)).planned
              : (await s.income(6)).amount,
          Money.parse('8500'),
        );
      },
    );

    test(
      'AC14 / RG01 ${kind.name} cancellation survives template revision and regeneration',
      () async {
        final s = await ScopedFixture.seed(f, kind: kind);
        final march = YearMonth(2027, 3);
        await s.service.apply(
          await s.service.preview(
            RecurringChange.cancel(templateId: s.templateId, month: march),
            through: december,
          ),
        );
        await s.service.apply(
          await s.service.preview(
            RecurringChange.revise(
              templateId: s.templateId,
              month: YearMonth(2027, 2),
              revision: s.revision(YearMonth(2027, 2)),
            ),
            through: december,
          ),
        );
        await generationService(f).ensureThrough(YearMonth(2028, 1));
        if (kind == EntryKind.expense) {
          expect((await s.expense(3)).isCancelled, isTrue);
          expect((await s.expense(3)).sourceVersionId, s.versionId);
        } else {
          expect((await s.income(3)).isCancelled, isTrue);
          expect((await s.income(3)).sourceVersionId, s.versionId);
        }
      },
    );

    test(
      'AC14 ${kind.name} stop preview covers materialized months beyond requested horizon and earlier stop stays stopped',
      () async {
        final s = await ScopedFixture.seed(f, kind: kind);
        final before = await snapshot(db);
        final preview = await s.service.preview(
          RecurringChange.stop(templateId: s.templateId, month: april),
          through: april,
        );
        expect(preview.impact.through, december);
        expect(
          preview.impact.expenseRemovals.length +
              preview.impact.incomeRemovals.length,
          9,
        );
        expect(await snapshot(db), before);
        await s.service.apply(preview);
        expect(
          (await f.recurring.getTemplate(s.templateId))!.stoppedFrom,
          april,
        );
        await s.service.apply(
          await s.service.preview(
            RecurringChange.stop(
              templateId: s.templateId,
              month: YearMonth(2027, 6),
            ),
            through: december,
          ),
        );
        expect(
          (await f.recurring.getTemplate(s.templateId))!.stoppedFrom,
          april,
        );
        await generationService(f).ensureThrough(YearMonth(2028, 1));
        expect(
          kind == EntryKind.expense
              ? (await f.expenses.getForTemplate(s.templateId)).length
              : (await f.income.getForTemplate(s.templateId)).length,
          3,
        );
      },
    );
  }

  test('AC13 / RG06 template changes and stop retain every field of paid, actual-zero, override, cancelled and overdue expenses', () async {
    final s = await ScopedFixture.seed(f);
    s.clock.date = LocalDate(2027, 5, 15);
    for (var month = 4; month <= 8; month++) {
      final old = await s.expense(month);
      await f.expenses.save(
        f.expense(
          id: old.id,
          templateId: s.templateId,
          versionId: s.versionId,
          month: old.month,
          actual: month == 5 || month == 6 ? Money.zero : null,
          paidOn: month == 5 ? LocalDate(2027, 5, 1) : null,
          override: month == 7,
          cancelled: month == 8,
          dueOn: month == 4 ? LocalDate(2027, 4, 30) : null,
        ),
      );
    }
    final protected = {
      for (var month = 4; month <= 8; month++)
        month: await stored('expense_entries', (await s.expense(month)).id!),
    };
    await s.service.apply(
      await s.service.preview(
        RecurringChange.revise(
          templateId: s.templateId,
          month: april,
          revision: s.revision(april),
        ),
        through: december,
      ),
    );
    await s.service.apply(
      await s.service.preview(
        RecurringChange.stop(templateId: s.templateId, month: april),
        through: december,
      ),
    );
    for (final entry in protected.entries) {
      expect(
        await stored('expense_entries', (await s.expense(entry.key)).id!),
        entry.value,
      );
    }
    expect(
      await f.expenses.getForTemplate(s.templateId),
      hasLength(8),
    ); // Jan-Mar plus five protected.
    expect(
      (await f.recurring.getVersions(s.templateId))
          .where((v) => v.id == s.versionId),
      hasLength(1),
    );
  });

  test('AC13 income overrides, cancellations and received dates survive template changes and stop', () async {
    final s = await ScopedFixture.seed(f, kind: EntryKind.income);
    for (var month = 4; month <= 6; month++) {
      final old = await s.income(month);
      await f.income.save(
        f.incomeRecord(
          id: old.id,
          templateId: s.templateId,
          versionId: s.versionId,
          month: old.month,
          amount: Money.zero,
          override: month == 4,
          cancelled: month == 5,
          receivedOn: month == 6 ? LocalDate(2027, 6, 1) : null,
        ),
      );
    }
    final protected = {
      for (var month = 4; month <= 6; month++)
        month: await stored('income_entries', (await s.income(month)).id!),
    };
    await s.service.apply(
      await s.service.preview(
        RecurringChange.revise(
          templateId: s.templateId,
          month: april,
          revision: s.revision(april),
        ),
        through: december,
      ),
    );
    await s.service.apply(
      await s.service.preview(
        RecurringChange.stop(templateId: s.templateId, month: april),
        through: december,
      ),
    );
    for (final entry in protected.entries) {
      expect(
        await stored('income_entries', (await s.income(entry.key)).id!),
        entry.value,
      );
    }
    expect(await f.income.getForTemplate(s.templateId), hasLength(6));
  });

  test('RG06 shortening installments starts remaining count at selected month, retains old IDs and protected trailing installments', () async {
    final s = await ScopedFixture.seed(
      f,
      expenseKind: ExpenseKind.installment,
      count: 6,
    );
    final june = await s.expense(6);
    await f.expenses.save(
      ExpenseRecord(
        id: june.id,
        sourceTemplateId: s.templateId,
        sourceVersionId: s.versionId,
        month: june.month,
        name: 'Paid last installment',
        kind: june.kind,
        planned: june.planned,
        actual: Money.zero,
        categoryId: f.root,
        paidOn: LocalDate(2027, 1, 15),
        installmentNumber: 6,
        installmentCount: 6,
      ),
    );
    final preview = await s.service.preview(
      RecurringChange.revise(
        templateId: s.templateId,
        month: april,
        revision: s.revision(
          april,
          expenseKind: ExpenseKind.installment,
          count: 1,
        ),
      ),
      through: december,
    );
    expect(preview.impact.expenseRemovals.map((r) => r.month), [
      YearMonth(2027, 5),
    ]);
    expect(preview.impact.retainedExpenses.any((r) => r.id == june.id), isTrue);
    final aprilId = (await s.expense(4)).id;
    await s.service.apply(preview);
    expect((await s.expense(4)).id, aprilId);
    expect((await s.expense(4)).installmentNumber, 1);
    expect((await s.expense(4)).installmentCount, 1);
    expect((await s.expense(6)).installmentNumber, 6);
    await generationService(f).ensureThrough(YearMonth(2028, 1));
    expect(
      (await f.expenses.getForTemplate(s.templateId)).map((r) => r.month),
      [
        for (final m in [1, 2, 3, 4, 6]) YearMonth(2027, m),
      ],
    );
  });

  test('AC12 direct monthly edit of paid installment preserves payment date, ordinal and template', () async {
    final s = await ScopedFixture.seed(
      f,
      expenseKind: ExpenseKind.installment,
      count: 6,
    );
    final old = await s.expense(3);
    await f.expenses.save(
      ExpenseRecord(
        id: old.id,
        sourceTemplateId: s.templateId,
        sourceVersionId: s.versionId,
        month: old.month,
        name: old.name,
        kind: old.kind,
        planned: old.planned,
        actual: Money.zero,
        categoryId: f.root,
        paidOn: LocalDate(2027, 4, 2),
        installmentNumber: 3,
        installmentCount: 6,
      ),
    );
    await s.service.apply(
      await s.service.preview(
        RecurringChange.month(
          templateId: s.templateId,
          month: old.month,
          edit: s.edit(actual: Money.parse('1800')),
        ),
        through: december,
      ),
    );
    final edited = await s.expense(3);
    expect(edited.actual, Money.parse('1800'));
    expect(edited.paidOn, LocalDate(2027, 4, 2));
    expect(edited.installmentNumber, 3);
    expect(edited.installmentCount, 6);
    expect((await s.expense(4)).planned, Money.parse('1500'));
  });

  for (final kind in EntryKind.values) {
    test(
      'RG01 ${kind.name} edit/cancel virtual months persist one override and tombstone',
      () async {
        final s = await ScopedFixture.seed(
          f,
          kind: kind,
          through: YearMonth(2027, 1),
        );
        await s.service.apply(
          await s.service.preview(
            RecurringChange.month(
              templateId: s.templateId,
              month: april,
              edit: s.edit(
                actual: kind == EntryKind.expense ? Money.zero : null,
              ),
            ),
            through: december,
          ),
        );
        await s.service.apply(
          await s.service.preview(
            RecurringChange.cancel(
              templateId: s.templateId,
              month: YearMonth(2027, 5),
            ),
            through: december,
          ),
        );
        await generationService(f).ensureThrough(december);
        if (kind == EntryKind.expense) {
          expect((await s.expense(4)).actual, Money.zero);
          expect((await s.expense(5)).isCancelled, isTrue);
          expect(await f.expenses.getForTemplate(s.templateId), hasLength(12));
        } else {
          expect((await s.income(4)).amount, Money.parse('1700'));
          expect((await s.income(5)).isCancelled, isTrue);
          expect(await f.income.getForTemplate(s.templateId), hasLength(12));
        }
      },
    );
  }

  test('AC13 edit creates missing future snapshots using new revision without rewriting missing earlier history', () async {
    final s = await ScopedFixture.seed(f, through: YearMonth(2027, 1));
    final preview = await s.service.preview(
      RecurringChange.revise(
        templateId: s.templateId,
        month: april,
        revision: s.revision(april),
      ),
      through: YearMonth(2027, 6),
    );
    expect(preview.impact.expenseSaves.every((r) => r.id == null), isTrue);
    await s.service.apply(preview);
    expect(await f.expenses.getForMonth(YearMonth(2027, 2)), isEmpty);
    await generationService(f).ensureThrough(YearMonth(2027, 6));
    expect((await s.expense(2)).planned, Money.parse('1500'));
    expect((await s.expense(4)).planned, Money.parse('8500'));
  });

  test('AC27 stale preview rejects intervening monthly edits, template changes, category rename, date changes and double confirmation', () async {
    final s = await ScopedFixture.seed(f);
    Future<ChangePreview> preview() => s.service.preview(
      RecurringChange.revise(
        templateId: s.templateId,
        month: april,
        revision: s.revision(april),
      ),
      through: december,
    );
    final old = await preview();
    await s.service.apply(
      await s.service.preview(
        RecurringChange.month(
          templateId: s.templateId,
          month: april,
          edit: s.edit(actual: Money.zero),
        ),
        through: december,
      ),
    );
    final before = await snapshot(db);
    await expectLater(s.service.apply(old), throwsA(isA<StaleChangePreview>()));
    expect(await snapshot(db), before);
    final renamed = await preview();
    await f.categories.rename(f.root, 'New category name');
    await expectLater(
      s.service.apply(renamed),
      throwsA(isA<StaleChangePreview>()),
    );
    final midnight = await preview();
    s.clock.date = LocalDate(2027, 1, 16);
    await expectLater(
      s.service.apply(midnight),
      throwsA(isA<StaleChangePreview>()),
    );
    final latest = await preview();
    await s.service.apply(latest);
    await expectLater(
      s.service.apply(latest),
      throwsA(isA<StaleChangePreview>()),
    );
    expect(
      const StaleChangePreview().message,
      contains('Review a new preview'),
    );
  });

  for (final kind in EntryKind.values) {
    test(
      'AC27 ${kind.name} injected write failure rolls back revisions and all rows; original preview can retry',
      () async {
        final s = await ScopedFixture.seed(f, kind: kind);
        final preview = await s.service.preview(
          RecurringChange.revise(
            templateId: s.templateId,
            month: april,
            revision: s.revision(april),
          ),
          through: december,
        );
        final before = await snapshot(db);
        final table = kind == EntryKind.expense
            ? 'expense_entries'
            : 'income_entries';
        await db.customStatement(
          "CREATE TEMP TRIGGER fail_scoped BEFORE UPDATE ON $table WHEN NEW.month='2027-06' BEGIN SELECT RAISE(ABORT, 'Injected scoped failure'); END",
        );
        await expectLater(
          s.service.apply(preview),
          throwsA(isA<SqliteException>()),
        );
        expect(await snapshot(db), before);
        await db.customStatement('DROP TRIGGER fail_scoped');
        await s.service.apply(preview);
        expect(
          kind == EntryKind.expense
              ? (await s.expense(6)).planned
              : (await s.income(6)).amount,
          Money.parse('8500'),
        );
      },
    );
  }

  test(
    'AC27 failed stop rolls back stop metadata and already removed occurrences',
    () async {
      final s = await ScopedFixture.seed(f);
      final preview = await s.service.preview(
        RecurringChange.stop(templateId: s.templateId, month: april),
        through: december,
      );
      final before = await snapshot(db);
      await db.customStatement(
        "CREATE TEMP TRIGGER fail_stop BEFORE DELETE ON expense_entries WHEN OLD.month='2027-06' BEGIN SELECT RAISE(ABORT, 'Injected stop failure'); END",
      );
      await expectLater(
        s.service.apply(preview),
        throwsA(isA<SqliteException>()),
      );
      expect(await snapshot(db), before);
      await db.customStatement('DROP TRIGGER fail_stop');
      await s.service.apply(preview);
      expect(await f.expenses.getForTemplate(s.templateId), hasLength(3));
    },
  );

  test('RG18 service provider uses overridden clock and shared repositories, missing plan fails without writes', () async {
    final s = await ScopedFixture.seed(f);
    final c = ProviderContainer.test(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(s.clock),
      ],
    );
    final service = c.read(scopedChangeServiceProvider);
    final preview = await service.preview(
      RecurringChange.stop(templateId: s.templateId, month: april),
      through: december,
    );
    await service.apply(preview);
    final before = await snapshot(db);
    await expectLater(
      service.preview(
        RecurringChange.stop(templateId: 999, month: april),
        through: december,
      ),
      throwsStateError,
    );
    expect(await snapshot(db), before);
  });

  for (final stop in [true, false]) {
    test(
      'RG22 ${stop ? "stop" : "revise"} preserves overdue months never materialized before the change',
      () async {
        final s = await ScopedFixture.seed(f, through: YearMonth(2027, 1));
        s.clock.date = LocalDate(2027, 8, 15);
        final change = stop
            ? RecurringChange.stop(templateId: s.templateId, month: april)
            : RecurringChange.revise(
                templateId: s.templateId,
                month: april,
                revision: s.revision(april),
              );
        final preview = await s.service.preview(change, through: april);
        expect(preview.impact.through, YearMonth(2027, 8));
        expect(
          preview.impact.retainedExpenses
              .where((r) => r.id == null)
              .map((r) => r.month),
          [for (var m = 4; m <= 7; m++) YearMonth(2027, m)],
        );
        await s.service.apply(preview);
        await generationService(f).ensureThrough(december);
        for (var m = 4; m <= 7; m++) {
          expect((await s.expense(m)).planned, Money.parse('1500'));
          expect((await s.expense(m)).sourceVersionId, s.versionId);
        }
        if (stop) {
          expect(await f.expenses.getForTemplate(s.templateId), hasLength(7));
        }
      },
    );
  }

  for (final kind in EntryKind.values) {
    test(
      'RG22 ${kind.name} stop preview includes scheduled removals before storage',
      () async {
        final s = await ScopedFixture.seed(
          f,
          kind: kind,
          through: YearMonth(2027, 1),
        );
        final before = await snapshot(db);
        final preview = await s.service.preview(
          RecurringChange.stop(templateId: s.templateId, month: april),
          through: december,
        );
        expect(
          preview.impact.expenseRemovals.length +
              preview.impact.incomeRemovals.length,
          9,
        );
        expect([
          ...preview.impact.expenseRemovals.map((r) => r.id),
          ...preview.impact.incomeRemovals.map((r) => r.id),
        ], everyElement(isNull));
        expect(await snapshot(db), before);
        await s.service.apply(preview);
        await generationService(f).ensureThrough(december);
        expect(
          kind == EntryKind.expense
              ? (await f.expenses.getForTemplate(s.templateId)).length
              : (await f.income.getForTemplate(s.templateId)).length,
          3,
        );
      },
    );
  }

  test('RG01 / RG04 file reopen preserves tombstones and two background connections reject a stale competing change', () async {
    final warn = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
      () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = warn,
    );
    final directory = Directory.systemTemp.createTempSync(
      'monthly_payment_scoped_',
    );
    addTearDown(() => directory.delete(recursive: true));
    AppDatabase open() => AppDatabase.open(
      directory: () async => directory,
      temporaryDirectory: () async => Directory.systemTemp,
    );
    final a = open();
    final b = open();
    late String before;
    try {
      final sa = await ScopedFixture.seed(DatabaseFixture(a));
      final sb = ScopedFixture(
        DatabaseFixture(b),
        sa.templateId,
        sa.versionId,
        sa.kind,
        sa.clock,
      );
      final first = await sa.service.preview(
        RecurringChange.revise(
          templateId: sa.templateId,
          month: april,
          revision: sa.revision(april),
        ),
        through: december,
      );
      final second = await sb.service.preview(
        RecurringChange.stop(templateId: sa.templateId, month: april),
        through: december,
      );
      final results = await Future.wait<Object?>([
        sa.service
            .apply(first)
            .then<Object?>((_) => null)
            .catchError((Object e) => e),
        sb.service
            .apply(second)
            .then<Object?>((_) => null)
            .catchError((Object e) => e),
      ]);
      expect(results.where((r) => r == null), hasLength(1));
      expect(results.whereType<StaleChangePreview>(), hasLength(1));
      await sa.service.apply(
        await sa.service.preview(
          RecurringChange.cancel(
            templateId: sa.templateId,
            month: YearMonth(2027, 3),
          ),
          through: december,
        ),
      );
      before = await snapshot(a);
    } finally {
      await a.close();
      await b.close();
    }
    final reopened = open();
    try {
      final fixture = DatabaseFixture(reopened);
      await generationService(fixture).ensureThrough(december);
      expect(await snapshot(reopened), before);
      expect(
        (await fixture.expenses.getForMonth(YearMonth(2027, 3)))
            .single
            .isCancelled,
        isTrue,
      );
      expect(
        await reopened.customSelect('PRAGMA foreign_key_check').get(),
        isEmpty,
      );
    } finally {
      await reopened.close();
    }
  });
}
