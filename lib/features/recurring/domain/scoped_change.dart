import '../../../core/domain/financial_records.dart';
import '../../../core/domain/local_date.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/year_month.dart';
import 'recurrence_engine.dart';

enum ChangeScope { monthOnly, fromMonth, stop, cancelMonth }

/// Complete editable monthly values. Payment date/status belong to payments;
/// monthly editing retains them and requires an actual amount for paid items.
final class MonthlyEdit {
  const MonthlyEdit({
    required this.name,
    required this.amount,
    this.actual,
    this.categoryId,
    this.subcategoryId,
    this.dueOn,
    this.receivedOn,
    this.notes = '',
  });
  final String name;
  final Money amount;
  final Money? actual;
  final int? categoryId;
  final int? subcategoryId;
  final LocalDate? dueOn;
  final LocalDate? receivedOn;
  final String notes;
}

final class RecurringChange {
  const RecurringChange.month({
    required this.templateId,
    required this.month,
    required MonthlyEdit this.edit,
  }) : scope = ChangeScope.monthOnly,
       revision = null;
  const RecurringChange.revise({
    required this.templateId,
    required this.month,
    required PlanVersion this.revision,
  }) : scope = ChangeScope.fromMonth,
       edit = null;
  const RecurringChange.stop({required this.templateId, required this.month})
    : scope = ChangeScope.stop,
      revision = null,
      edit = null;
  const RecurringChange.cancel({required this.templateId, required this.month})
    : scope = ChangeScope.cancelMonth,
      revision = null,
      edit = null;
  final int templateId;
  final YearMonth month;
  final ChangeScope scope;
  final MonthlyEdit? edit;
  final PlanVersion? revision;
}

final class RecurringState {
  RecurringState({
    required this.template,
    required List<PlanVersion> versions,
    required List<ExpenseRecord> expenses,
    required List<IncomeRecord> income,
    required List<CategoryRecord> categories,
  }) : versions = List.unmodifiable(versions),
       expenses = List.unmodifiable(expenses),
       income = List.unmodifiable(income),
       categories = List.unmodifiable(categories);
  final PlanTemplate template;
  final List<PlanVersion> versions;
  final List<ExpenseRecord> expenses;
  final List<IncomeRecord> income;
  final List<CategoryRecord> categories;
}

/// Immutable write set and impact preview. New revision source IDs use -1 until
/// the transaction inserts that revision and replaces the placeholder.
final class ChangePlan {
  ChangePlan({
    required this.change,
    required this.through,
    required this.stoppedFrom,
    List<PlanVersion> versionUpdates = const [],
    this.newVersion,
    List<ExpenseRecord> expenseSaves = const [],
    List<ExpenseRecord> expenseRemovals = const [],
    List<IncomeRecord> incomeSaves = const [],
    List<IncomeRecord> incomeRemovals = const [],
    List<ExpenseRecord> retainedExpenses = const [],
    List<IncomeRecord> retainedIncome = const [],
  }) : versionUpdates = List.unmodifiable(versionUpdates),
       expenseSaves = List.unmodifiable(expenseSaves),
       expenseRemovals = List.unmodifiable(expenseRemovals),
       incomeSaves = List.unmodifiable(incomeSaves),
       incomeRemovals = List.unmodifiable(incomeRemovals),
       retainedExpenses = List.unmodifiable(retainedExpenses),
       retainedIncome = List.unmodifiable(retainedIncome);
  final RecurringChange change;
  final YearMonth through;
  final YearMonth? stoppedFrom;
  final List<PlanVersion> versionUpdates;
  final PlanVersion? newVersion;
  final List<ExpenseRecord> expenseSaves;
  final List<ExpenseRecord> expenseRemovals;
  final List<IncomeRecord> incomeSaves;
  final List<IncomeRecord> incomeRemovals;
  final List<ExpenseRecord> retainedExpenses;
  final List<IncomeRecord> retainedIncome;
}

PlanVersion revisionSnapshot(
  PlanVersion v, {
  int? id,
  YearMonth? until,
  bool superseded = false,
}) => PlanVersion(
  id: id,
  templateId: v.templateId,
  kind: v.kind,
  fromMonth: v.fromMonth,
  untilMonth: until,
  isSuperseded: superseded,
  name: v.name.trim(),
  amount: v.amount,
  expenseKind: v.expenseKind,
  categoryId: v.categoryId,
  subcategoryId: v.subcategoryId,
  dueDay: v.dueDay,
  installmentCount: v.installmentCount,
  notes: v.notes,
);

ExpenseRecord expenseIdentity(
  ExpenseRecord r, {
  int? id,
  int? versionId,
  bool? cancelled,
}) => ExpenseRecord(
  id: id ?? r.id,
  sourceTemplateId: r.sourceTemplateId,
  sourceVersionId: versionId ?? r.sourceVersionId,
  month: r.month,
  name: r.name,
  kind: r.kind,
  planned: r.planned,
  actual: r.actual,
  categoryId: r.categoryId,
  subcategoryId: r.subcategoryId,
  dueOn: r.dueOn,
  paidOn: r.paidOn,
  isOverride: cancelled == null ? r.isOverride : true,
  isCancelled: cancelled ?? r.isCancelled,
  installmentNumber: r.installmentNumber,
  installmentCount: r.installmentCount,
  notes: r.notes,
);

IncomeRecord incomeIdentity(
  IncomeRecord r, {
  int? id,
  int? versionId,
  bool? cancelled,
}) => IncomeRecord(
  id: id ?? r.id,
  sourceTemplateId: r.sourceTemplateId,
  sourceVersionId: versionId ?? r.sourceVersionId,
  month: r.month,
  name: r.name,
  amount: r.amount,
  receivedOn: r.receivedOn,
  isOverride: cancelled == null ? r.isOverride : true,
  isCancelled: cancelled ?? r.isCancelled,
  notes: r.notes,
);

/// Pure planning; persistence and stale-preview detection live in the service.
final class ScopedChangePlanner {
  const ScopedChangePlanner();

  ChangePlan plan(
    RecurringState state,
    RecurringChange change,
    YearMonth through,
    LocalDate today,
  ) {
    if (state.template.id != change.templateId ||
        through.compareTo(change.month) < 0) {
      throw ArgumentError('Invalid template or preview range.');
    }
    var horizon = through.compareTo(today.yearMonth) < 0
        ? today.yearMonth
        : through;
    for (final month in [
      ...state.expenses.map((e) => e.month),
      ...state.income.map((e) => e.month),
    ]) {
      if (month.compareTo(horizon) > 0) horizon = month;
    }
    if (change.scope == ChangeScope.monthOnly ||
        change.scope == ChangeScope.cancelMonth) {
      return _monthly(state, change, horizon);
    }
    final updates = <PlanVersion>[];
    PlanVersion? added;
    var stopped = state.template.stoppedFrom;
    if (change.scope == ChangeScope.stop) {
      if (stopped == null || change.month.compareTo(stopped) < 0) {
        stopped = change.month;
      }
    } else {
      final draft = change.revision!;
      if (draft.id != null ||
          draft.templateId != change.templateId ||
          draft.kind != state.template.kind ||
          draft.fromMonth != change.month ||
          draft.untilMonth != null ||
          draft.isSuperseded ||
          (stopped != null && change.month.compareTo(stopped) >= 0)) {
        throw ArgumentError(
          'Expected a new revision starting in the selected active month.',
        );
      }
      added = revisionSnapshot(draft, id: -1);
      _category(state, added.kind, added.categoryId, added.subcategoryId);
      for (final version in state.versions.where((v) => !v.isSuperseded)) {
        if (version.fromMonth.compareTo(change.month) >= 0) {
          updates.add(
            revisionSnapshot(
              version,
              id: version.id,
              until: version.untilMonth,
              superseded: true,
            ),
          );
        } else if (version.untilMonth == null ||
            version.untilMonth!.compareTo(change.month) > 0) {
          updates.add(
            revisionSnapshot(version, id: version.id, until: change.month),
          );
        }
      }
    }
    final updateIds = updates.map((v) => v.id).toSet();
    final versions = [
      for (final v in state.versions)
        if (!updateIds.contains(v.id)) v,
      ...updates,
      ?added,
    ];
    final projected = const RecurrenceEngine().generate(
      template: PlanTemplate(
        id: state.template.id,
        kind: state.template.kind,
        stoppedFrom: stopped,
      ),
      versions: versions,
      through: horizon,
    );
    final expenseCandidates = {
      for (final e in projected.expenses)
        if (e.month.compareTo(change.month) >= 0) e.month: e,
    };
    final incomeCandidates = {
      for (final e in projected.income)
        if (e.month.compareTo(change.month) >= 0) e.month: e,
    };
    final expenseSaves = <ExpenseRecord>[];
    final expenseRemovals = <ExpenseRecord>[];
    final retainedExpenses = <ExpenseRecord>[];
    for (final row in state.expenses) {
      final candidate = expenseCandidates.remove(row.month);
      if (row.month.compareTo(change.month) < 0 ||
          row.isPaid ||
          row.isOverride ||
          row.actual != null ||
          row.isCancelled ||
          isOverdue(row, today)) {
        retainedExpenses.add(row);
      } else if (candidate == null) {
        expenseRemovals.add(row);
      } else {
        expenseSaves.add(expenseIdentity(candidate, id: row.id));
      }
    }
    final incomeSaves = <IncomeRecord>[];
    final incomeRemovals = <IncomeRecord>[];
    final retainedIncome = <IncomeRecord>[];
    for (final row in state.income) {
      final candidate = incomeCandidates.remove(row.month);
      if (row.month.compareTo(change.month) < 0 ||
          row.isOverride ||
          row.isCancelled ||
          row.receivedOn != null) {
        retainedIncome.add(row);
      } else if (candidate == null) {
        incomeRemovals.add(row);
      } else {
        incomeSaves.add(incomeIdentity(candidate, id: row.id));
      }
    }
    // A schedule can contain arrears even when no screen has materialized those
    // months yet. Preserve those old snapshots before replacing/stopping it,
    // and include non-materialized future removals in the confirmation impact.
    final original = const RecurrenceEngine().generate(
      template: state.template,
      versions: state.versions,
      through: horizon,
    );
    final storedExpenses = state.expenses.map((r) => r.month).toSet();
    for (final row in original.expenses) {
      if (row.month.compareTo(change.month) < 0 ||
          storedExpenses.contains(row.month)) {
        continue;
      }
      if (isOverdue(row, today)) {
        expenseCandidates.remove(row.month);
        retainedExpenses.add(row);
        expenseSaves.add(row);
      } else if (!expenseCandidates.containsKey(row.month)) {
        expenseRemovals.add(row);
      }
    }
    final storedIncome = state.income.map((r) => r.month).toSet();
    for (final row in original.income) {
      if (row.month.compareTo(change.month) >= 0 &&
          !storedIncome.contains(row.month) &&
          !incomeCandidates.containsKey(row.month)) {
        incomeRemovals.add(row);
      }
    }
    return ChangePlan(
      change: change,
      through: horizon,
      stoppedFrom: stopped,
      versionUpdates: updates,
      newVersion: added,
      expenseSaves: [...expenseSaves, ...expenseCandidates.values],
      expenseRemovals: expenseRemovals,
      incomeSaves: [...incomeSaves, ...incomeCandidates.values],
      incomeRemovals: incomeRemovals,
      retainedExpenses: retainedExpenses,
      retainedIncome: retainedIncome,
    );
  }

  ChangePlan _monthly(
    RecurringState state,
    RecurringChange change,
    YearMonth horizon,
  ) {
    final projected = const RecurrenceEngine().generate(
      template: state.template,
      versions: state.versions,
      through: change.month,
    );
    ExpenseRecord? expense;
    IncomeRecord? income;
    for (final row in [...projected.expenses, ...state.expenses]) {
      if (row.month == change.month) expense = row;
    }
    for (final row in [...projected.income, ...state.income]) {
      if (row.month == change.month) income = row;
    }
    if (expense == null && income == null) {
      throw StateError('No occurrence exists in the selected month.');
    }
    if (change.scope == ChangeScope.cancelMonth) {
      if (expense?.isPaid == true) {
        throw StateError('Undo payment before cancelling this occurrence.');
      }
      return ChangePlan(
        change: change,
        through: horizon,
        stoppedFrom: state.template.stoppedFrom,
        expenseSaves: [
          if (expense != null) expenseIdentity(expense, cancelled: true),
        ],
        incomeSaves: [
          if (income != null) incomeIdentity(income, cancelled: true),
        ],
      );
    }
    if (expense?.isCancelled == true || income?.isCancelled == true) {
      throw StateError('Cancelled occurrences cannot be edited.');
    }
    final edit = change.edit!;
    if (edit.name.trim().isEmpty ||
        edit.amount.satang < 0 ||
        (edit.actual != null && edit.actual!.satang < 0) ||
        (edit.dueOn != null && edit.dueOn!.yearMonth != change.month) ||
        (edit.receivedOn != null &&
            edit.receivedOn!.yearMonth != change.month)) {
      throw ArgumentError(
        'Enter a name, non-negative amounts and dates within the selected month.',
      );
    }
    _category(state, state.template.kind, edit.categoryId, edit.subcategoryId);
    if (expense != null) {
      if (edit.receivedOn != null || (expense.isPaid && edit.actual == null)) {
        throw ArgumentError('Invalid expense or paid amount fields.');
      }
      expense = ExpenseRecord(
        id: expense.id,
        sourceTemplateId: expense.sourceTemplateId,
        sourceVersionId: expense.sourceVersionId,
        month: expense.month,
        name: edit.name.trim(),
        kind: expense.kind,
        planned: edit.amount,
        actual: edit.actual,
        categoryId: edit.categoryId!,
        subcategoryId: edit.subcategoryId,
        dueOn: edit.dueOn,
        paidOn: expense.paidOn,
        isOverride: true,
        installmentNumber: expense.installmentNumber,
        installmentCount: expense.installmentCount,
        notes: edit.notes,
      );
    } else {
      if (edit.actual != null || edit.dueOn != null) {
        throw ArgumentError('Income cannot have expense fields.');
      }
      income = IncomeRecord(
        id: income!.id,
        sourceTemplateId: income.sourceTemplateId,
        sourceVersionId: income.sourceVersionId,
        month: income.month,
        name: edit.name.trim(),
        amount: edit.amount,
        receivedOn: edit.receivedOn,
        isOverride: true,
        notes: edit.notes,
      );
    }
    return ChangePlan(
      change: change,
      through: horizon,
      stoppedFrom: state.template.stoppedFrom,
      expenseSaves: [?expense],
      incomeSaves: [?income],
    );
  }

  static void _category(
    RecurringState state,
    EntryKind kind,
    int? root,
    int? child,
  ) {
    if (kind == EntryKind.income) {
      if (root != null || child != null) {
        throw ArgumentError('Income cannot have categories.');
      }
    } else if (!state.categories.any((c) => c.id == root && c.isRoot) ||
        (child != null &&
            !state.categories.any(
              (c) => c.id == child && c.parentId == root,
            ))) {
      throw ArgumentError(
        'Choose a valid main category and matching subcategory.',
      );
    }
  }
}
