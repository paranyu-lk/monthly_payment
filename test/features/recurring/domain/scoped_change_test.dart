import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:monthly_payment/features/recurring/domain/scoped_change.dart';

void main() {
  const planner = ScopedChangePlanner();
  final jan = YearMonth(2027, 1);
  final april = YearMonth(2027, 4);
  final june = YearMonth(2027, 6);
  final today = LocalDate(2027, 1, 15);
  PlanVersion version({
    int? id = 11,
    int templateId = 1,
    EntryKind kind = EntryKind.expense,
    YearMonth? from,
    YearMonth? until,
    bool superseded = false,
    String name = 'Bill',
    Money amount = const Money.fromSatang(1000),
    int? category = 7,
    int? child = 8,
  }) => PlanVersion(
    id: id,
    templateId: templateId,
    kind: kind,
    fromMonth: from ?? jan,
    untilMonth: until,
    isSuperseded: superseded,
    name: name,
    amount: amount,
    expenseKind: kind == EntryKind.expense ? ExpenseKind.variable : null,
    categoryId: kind == EntryKind.expense ? category : null,
    subcategoryId: kind == EntryKind.expense ? child : null,
  );
  RecurringState state({
    EntryKind kind = EntryKind.expense,
    List<PlanVersion>? versions,
    List<ExpenseRecord> expenses = const [],
    List<IncomeRecord> income = const [],
    YearMonth? stopped,
  }) => RecurringState(
    template: PlanTemplate(id: 1, kind: kind, stoppedFrom: stopped),
    versions: versions ?? [version(kind: kind)],
    expenses: expenses,
    income: income,
    categories: const [
      CategoryRecord(id: 7, name: 'Root'),
      CategoryRecord(id: 8, name: 'Child', parentId: 7),
      CategoryRecord(id: 9, name: 'Other'),
    ],
  );
  ExpenseRecord expense({
    bool paid = false,
    bool cancelled = false,
    YearMonth? month,
  }) => ExpenseRecord(
    id: 21,
    sourceTemplateId: 1,
    sourceVersionId: 11,
    month: month ?? april,
    name: 'Stored',
    kind: ExpenseKind.variable,
    planned: Money.zero,
    actual: paid ? Money.zero : null,
    categoryId: 7,
    paidOn: paid ? LocalDate(2027, 5, 1) : null,
    isCancelled: cancelled,
  );
  IncomeRecord income({bool cancelled = false}) => IncomeRecord(
    id: 22,
    sourceTemplateId: 1,
    sourceVersionId: 11,
    month: april,
    name: 'Salary',
    amount: Money.zero,
    isCancelled: cancelled,
    receivedOn: LocalDate(2027, 4, 1),
  );
  ChangePlan plan(RecurringState s, RecurringChange change) =>
      planner.plan(s, change, june, today);
  RecurringChange month(MonthlyEdit edit) =>
      RecurringChange.month(templateId: 1, month: april, edit: edit);

  test('AC25 scope rejects another template and an invalid preview horizon without mutating state', () {
    final s = state();
    expect(
      () => plan(s, RecurringChange.stop(templateId: 2, month: april)),
      throwsArgumentError,
    );
    expect(
      () => planner.plan(
        s,
        RecurringChange.stop(templateId: 1, month: june),
        april,
        today,
      ),
      throwsArgumentError,
    );
    expect(() => s.versions.clear(), throwsUnsupportedError);
    expect(s.versions.single.fromMonth, jan);
  });

  test('AC25 revision drafts must match template/kind/month, cannot be persisted, superseded, ended or resume a stopped schedule', () {
    for (final invalid in [
      version(),
      version(id: null, templateId: 2, from: april),
      version(id: null, kind: EntryKind.income, from: april),
      version(id: null),
      version(id: null, from: april, until: june),
      version(id: null, from: april, superseded: true),
      version(id: null, from: april, name: ' '),
      version(id: null, from: april, amount: const Money.fromSatang(-1)),
      version(id: null, from: april, category: 999),
      version(id: null, from: april, child: 9),
    ]) {
      expect(
        () => plan(
          state(),
          RecurringChange.revise(
            templateId: 1,
            month: april,
            revision: invalid,
          ),
        ),
        throwsArgumentError,
      );
    }
    expect(
      () => plan(
        state(stopped: april),
        RecurringChange.revise(
          templateId: 1,
          month: april,
          revision: version(id: null, from: april),
        ),
      ),
      throwsArgumentError,
    );
  });

  test('AC25 monthly validation rejects blank/negative amounts, wrong dates and mismatched categories', () {
    for (final invalid in [
      const MonthlyEdit(name: ' ', amount: Money.zero, categoryId: 7),
      const MonthlyEdit(
        name: 'Bill',
        amount: Money.fromSatang(-1),
        categoryId: 7,
      ),
      const MonthlyEdit(
        name: 'Bill',
        amount: Money.zero,
        actual: Money.fromSatang(-1),
        categoryId: 7,
      ),
      MonthlyEdit(
        name: 'Bill',
        amount: Money.zero,
        categoryId: 7,
        dueOn: LocalDate(2027, 5, 1),
      ),
      MonthlyEdit(
        name: 'Bill',
        amount: Money.zero,
        categoryId: 7,
        receivedOn: LocalDate(2027, 5, 1),
      ),
      const MonthlyEdit(name: 'Bill', amount: Money.zero),
      const MonthlyEdit(name: 'Bill', amount: Money.zero, categoryId: 8),
      const MonthlyEdit(
        name: 'Bill',
        amount: Money.zero,
        categoryId: 7,
        subcategoryId: 9,
      ),
      MonthlyEdit(
        name: 'Bill',
        amount: Money.zero,
        categoryId: 7,
        receivedOn: LocalDate(2027, 4, 1),
      ),
    ]) {
      expect(() => plan(state(), month(invalid)), throwsArgumentError);
    }
    expect(
      () => plan(
        state(expenses: [expense(paid: true)]),
        month(
          const MonthlyEdit(name: 'Bill', amount: Money.zero, categoryId: 7),
        ),
      ),
      throwsArgumentError,
    );
  });

  test('AC25 income monthly edits cannot contain actual, due dates or category fields', () {
    final s = state(kind: EntryKind.income);
    for (final invalid in [
      const MonthlyEdit(name: 'Salary', amount: Money.zero, actual: Money.zero),
      MonthlyEdit(
        name: 'Salary',
        amount: Money.zero,
        dueOn: LocalDate(2027, 4, 1),
      ),
      const MonthlyEdit(name: 'Salary', amount: Money.zero, categoryId: 7),
      const MonthlyEdit(name: 'Salary', amount: Money.zero, subcategoryId: 8),
    ]) {
      expect(() => plan(s, month(invalid)), throwsArgumentError);
    }
  });

  test('RG01 / AC12 cancel rejects paid expenses and monthly edits reject tombstones or nonexistent occurrences', () {
    expect(
      () => plan(
        state(expenses: [expense(paid: true)]),
        RecurringChange.cancel(templateId: 1, month: april),
      ),
      throwsStateError,
    );
    expect(
      () => plan(
        state(expenses: [expense(cancelled: true)]),
        month(
          const MonthlyEdit(name: 'Bill', amount: Money.zero, categoryId: 7),
        ),
      ),
      throwsStateError,
    );
    expect(
      () => plan(
        state(kind: EntryKind.income, income: [income(cancelled: true)]),
        month(const MonthlyEdit(name: 'Salary', amount: Money.zero)),
      ),
      throwsStateError,
    );
    for (final change in [
      RecurringChange.cancel(templateId: 1, month: april),
      month(const MonthlyEdit(name: 'Bill', amount: Money.zero, categoryId: 7)),
    ]) {
      expect(() => plan(state(versions: []), change), throwsStateError);
    }
  });

  test('RG01 cancel virtual income persists a source-linked tombstone and keeps existing cancellation metadata', () {
    final virtual = plan(
      state(kind: EntryKind.income),
      RecurringChange.cancel(templateId: 1, month: april),
    ).incomeSaves.single;
    expect(virtual.id, isNull);
    expect(virtual.sourceTemplateId, 1);
    expect(virtual.sourceVersionId, 11);
    expect(virtual.isCancelled, isTrue);
    expect(virtual.isOverride, isTrue);
    final existing = plan(
      state(kind: EntryKind.income, income: [income(cancelled: true)]),
      RecurringChange.cancel(templateId: 1, month: april),
    ).incomeSaves.single;
    expect(existing.id, 22);
    expect(existing.receivedOn, LocalDate(2027, 4, 1));
  });

  test('AC12 monthly income can override a virtual month without touching other months', () {
    final result = plan(
      state(kind: EntryKind.income),
      month(
        MonthlyEdit(
          name: ' Extra salary ',
          amount: Money.zero,
          receivedOn: LocalDate(2027, 4, 15),
          notes: 'Notes',
        ),
      ),
    );
    expect(result.incomeSaves.single.name, 'Extra salary');
    expect(result.incomeSaves.single.amount, Money.zero);
    expect(result.incomeSaves.single.receivedOn, LocalDate(2027, 4, 15));
    expect(result.incomeSaves.single.notes, 'Notes');
    expect(result.versionUpdates, isEmpty);
    expect(result.expenseSaves, isEmpty);
  });

  test('AC13 completed earlier revisions and superseded versions remain untouched; preview lists are immutable', () {
    final old = version(until: YearMonth(2027, 2));
    final superseded = version(id: 12, from: april, superseded: true);
    final s = state(versions: [old, superseded]);
    final result = plan(
      s,
      RecurringChange.revise(
        templateId: 1,
        month: april,
        revision: version(id: null, from: april),
      ),
    );
    expect(result.versionUpdates, isEmpty);
    expect(result.newVersion!.id, -1);
    expect(result.expenseSaves.map((r) => r.month), [
      april,
      YearMonth(2027, 5),
      june,
    ]);
    expect(() => result.expenseSaves.clear(), throwsUnsupportedError);
    expect(s.versions, [old, superseded]);
  });

  test('RG06 stop before a future start creates no rows and can move an existing stop earlier', () {
    final result = plan(
      state(
        versions: [version(from: june)],
        stopped: YearMonth(2027, 5),
      ),
      RecurringChange.stop(templateId: 1, month: april),
    );
    expect(result.stoppedFrom, april);
    expect(result.expenseSaves, isEmpty);
    expect(result.expenseRemovals, isEmpty);
    final draft = plan(
      state(versions: []),
      RecurringChange.stop(templateId: 1, month: april),
    );
    expect(draft.expenseSaves, isEmpty);
  });

  test('RG06 overdue obligation retained by stop stays in its original month while future virtual rows are removed', () {
    final row = expense(month: april);
    final result = planner.plan(
      state(expenses: [row]),
      RecurringChange.stop(templateId: 1, month: april),
      june,
      LocalDate(2027, 5, 1),
    );
    expect(result.retainedExpenses.single, same(row));
    expect(result.expenseRemovals.map((r) => r.month), [
      YearMonth(2027, 5),
      june,
    ]);
    expect(result.expenseRemovals.every((r) => r.id == null), isTrue);
  });
}
