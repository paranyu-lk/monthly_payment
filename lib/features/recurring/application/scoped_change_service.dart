import 'dart:convert';

import '../../../core/domain/clock.dart';
import '../../../core/domain/financial_records.dart';
import '../../../core/domain/local_date.dart';
import '../../../core/domain/year_month.dart';
import '../domain/scoped_change.dart';

final class StaleChangePreview implements Exception {
  const StaleChangePreview();
  String get message => 'The plan changed. Review a new preview before saving.';
}

/// Only the service can create a confirmation token. No writes happen while
/// previewing. The immutable impact includes the exact selected month/horizon.
final class ChangePreview {
  const ChangePreview._(this.impact, this._fingerprint);
  final ChangePlan impact;
  final String _fingerprint;
}

final class ScopedChangeService {
  const ScopedChangeService({
    required this.recurring,
    required this.expenses,
    required this.income,
    required this.categories,
    required this.work,
    required this.clock,
    this.planner = const ScopedChangePlanner(),
  });
  final RecurringRepository recurring;
  final ExpenseRepository expenses;
  final IncomeRepository income;
  final CategoryRepository categories;
  final UnitOfWork work;
  final Clock clock;
  final ScopedChangePlanner planner;

  Future<ChangePreview> preview(
    RecurringChange change, {
    required YearMonth through,
  }) => work.run(() async {
    final state = await _load(change.templateId);
    final today = clock.today();
    return ChangePreview._(
      planner.plan(state, change, through, today),
      _fingerprint(state, today),
    );
  });

  /// Revalidate and apply inside the same transaction: stale confirmations,
  /// including a changed local date, cannot race a payment or another edit.
  Future<void> apply(ChangePreview preview) => work.run(() async {
    final plan = preview.impact;
    final state = await _load(plan.change.templateId);
    if (_fingerprint(state, clock.today()) != preview._fingerprint) {
      throw const StaleChangePreview();
    }
    for (final version in plan.versionUpdates) {
      await recurring.saveVersion(version);
    }
    int? versionId;
    if (plan.newVersion != null) {
      versionId = await recurring.saveVersion(
        revisionSnapshot(plan.newVersion!),
      );
    }
    if (plan.stoppedFrom != state.template.stoppedFrom) {
      await recurring.setStoppedFrom(state.template.id, plan.stoppedFrom);
    }
    for (final row in plan.expenseRemovals) {
      if (row.id != null) await expenses.delete(row.id!);
    }
    for (final row in plan.incomeRemovals) {
      if (row.id != null) await income.delete(row.id!);
    }
    for (final row in plan.expenseSaves) {
      await expenses.save(
        row.sourceVersionId == -1
            ? expenseIdentity(row, versionId: versionId!)
            : row,
      );
    }
    for (final row in plan.incomeSaves) {
      await income.save(
        row.sourceVersionId == -1
            ? incomeIdentity(row, versionId: versionId!)
            : row,
      );
    }
  });

  Future<RecurringState> _load(int templateId) async {
    final template = await recurring.getTemplate(templateId);
    if (template == null) throw StateError('Recurring plan not found.');
    return RecurringState(
      template: template,
      versions: await recurring.getVersions(templateId),
      expenses: await expenses.getForTemplate(templateId),
      income: await income.getForTemplate(templateId),
      categories: await categories.getAll(),
    );
  }

  static String _fingerprint(RecurringState s, LocalDate today) => jsonEncode([
    today.toString(),
    s.template.id,
    s.template.kind.name,
    s.template.stoppedFrom?.toString(),
    [
      for (final v in s.versions)
        [
          v.id,
          v.templateId,
          v.kind.name,
          v.fromMonth.toString(),
          v.untilMonth?.toString(),
          v.isSuperseded,
          v.name,
          v.amount.satang,
          v.expenseKind?.name,
          v.categoryId,
          v.subcategoryId,
          v.dueDay,
          v.installmentCount,
          v.notes,
        ],
    ],
    [
      for (final r in s.expenses)
        [
          r.id,
          r.sourceTemplateId,
          r.sourceVersionId,
          r.month.toString(),
          r.name,
          r.kind.name,
          r.planned.satang,
          r.actual?.satang,
          r.categoryId,
          r.subcategoryId,
          r.dueOn?.toString(),
          r.paidOn?.toString(),
          r.isOverride,
          r.isCancelled,
          r.installmentNumber,
          r.installmentCount,
          r.notes,
        ],
    ],
    [
      for (final r in s.income)
        [
          r.id,
          r.sourceTemplateId,
          r.sourceVersionId,
          r.month.toString(),
          r.name,
          r.amount.satang,
          r.receivedOn?.toString(),
          r.isOverride,
          r.isCancelled,
          r.notes,
        ],
    ],
    [
      for (final c in s.categories) [c.id, c.name, c.parentId],
    ],
  ]);
}
