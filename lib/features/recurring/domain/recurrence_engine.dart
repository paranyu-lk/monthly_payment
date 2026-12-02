import '../../../core/domain/financial_records.dart';
import '../../../core/domain/local_date.dart';
import '../../../core/domain/year_month.dart';

/// New snapshots only. Existing payments, overrides and cancellations are
/// reconciled separately by the scoped-edit use cases, never by generation.
final class GeneratedOccurrences {
  GeneratedOccurrences({
    required List<ExpenseRecord> expenses,
    required List<IncomeRecord> income,
  }) : expenses = List.unmodifiable(expenses),
       income = List.unmodifiable(income);

  final List<ExpenseRecord> expenses;
  final List<IncomeRecord> income;
}

/// Pure projection of persisted templates into calendar-month snapshots.
/// No clock, database, payment history or UI state influences the schedule.
final class RecurrenceEngine {
  const RecurrenceEngine();

  GeneratedOccurrences generate({
    required PlanTemplate template,
    required List<PlanVersion> versions,
    required YearMonth through,
  }) {
    final active = versions.where((v) => !v.isSuperseded).toList()
      ..sort((a, b) => a.fromMonth.compareTo(b.fromMonth));
    PlanVersion? previous;
    for (final version in active) {
      _validate(template, version);
      if (previous != null &&
          (previous.untilMonth == null ||
              version.fromMonth.compareTo(previous.untilMonth!) < 0)) {
        throw StateError('Active template revisions overlap.');
      }
      previous = version;
    }
    final expenses = <ExpenseRecord>[];
    final income = <IncomeRecord>[];
    for (final version in active) {
      final first = _index(version.fromMonth);
      for (var index = first; index <= _index(through); index++) {
        final month = YearMonth(index ~/ 12 + 1, index % 12 + 1);
        if ((version.untilMonth != null &&
                month.compareTo(version.untilMonth!) >= 0) ||
            (template.stoppedFrom != null &&
                month.compareTo(template.stoppedFrom!) >= 0)) {
          break;
        }
        final ordinal = index - first + 1;
        if (version.installmentCount != null &&
            ordinal > version.installmentCount!) {
          break;
        }
        if (template.kind == EntryKind.income) {
          income.add(
            IncomeRecord(
              sourceTemplateId: template.id,
              sourceVersionId: version.id,
              month: month,
              name: version.name,
              amount: version.amount,
              notes: version.notes,
            ),
          );
        } else {
          expenses.add(
            ExpenseRecord(
              sourceTemplateId: template.id,
              sourceVersionId: version.id,
              month: month,
              name: version.name,
              kind: version.expenseKind!,
              planned: version.amount,
              categoryId: version.categoryId!,
              subcategoryId: version.subcategoryId,
              dueOn: version.dueDay == null
                  ? null
                  : LocalDate(
                      month.year,
                      month.month,
                      month.clampDay(version.dueDay!),
                    ),
              installmentNumber: version.installmentCount == null
                  ? null
                  : ordinal,
              installmentCount: version.installmentCount,
              notes: version.notes,
            ),
          );
        }
      }
    }
    return GeneratedOccurrences(expenses: expenses, income: income);
  }

  static int _index(YearMonth month) => (month.year - 1) * 12 + month.month - 1;

  static void _validate(PlanTemplate template, PlanVersion version) {
    if (version.id == null ||
        version.templateId != template.id ||
        version.kind != template.kind ||
        version.name.trim().isEmpty ||
        version.amount.satang < 0 ||
        (version.untilMonth != null &&
            version.untilMonth!.compareTo(version.fromMonth) <= 0)) {
      throw ArgumentError('Expected a valid persisted template revision.');
    }
    if (version.kind == EntryKind.income) {
      if (version.expenseKind != null ||
          version.categoryId != null ||
          version.subcategoryId != null ||
          version.dueDay != null ||
          version.installmentCount != null) {
        throw ArgumentError('Salary cannot have expense schedule fields.');
      }
    } else {
      if (version.expenseKind == null ||
          version.categoryId == null ||
          (version.dueDay != null &&
              (version.dueDay! < 1 || version.dueDay! > 31)) ||
          (version.expenseKind == ExpenseKind.installment
              ? version.installmentCount == null ||
                    version.installmentCount! <= 0
              : version.installmentCount != null)) {
        throw ArgumentError('Invalid expense schedule fields.');
      }
    }
  }
}

/// Calendar status only. Overdue items remain in their original month.
bool isOverdue(ExpenseRecord expense, LocalDate today) {
  if (expense.isPaid || expense.isCancelled) return false;
  final deadline =
      expense.dueOn ??
      LocalDate(
        expense.month.year,
        expense.month.month,
        expense.month.daysInMonth,
      );
  return today.compareTo(deadline) > 0;
}
