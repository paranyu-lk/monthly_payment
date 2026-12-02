import '../../../core/domain/financial_records.dart';
import '../../../core/domain/year_month.dart';
import '../domain/recurrence_engine.dart';

final class GenerationResult {
  const GenerationResult({
    required this.expensesCreated,
    required this.incomeCreated,
  });
  final int expensesCreated;
  final int incomeCreated;
}

/// Materialize missing months from every template's start through [through].
/// A single database transaction serializes competing generators and rolls back
/// the entire batch on failure. Existing rows (including tombstones) win.
final class PlanGenerationService {
  const PlanGenerationService({
    required this.recurring,
    required this.expenses,
    required this.income,
    required this.work,
    this.engine = const RecurrenceEngine(),
  });

  final RecurringRepository recurring;
  final ExpenseRepository expenses;
  final IncomeRepository income;
  final UnitOfWork work;
  final RecurrenceEngine engine;

  Future<GenerationResult> ensureThrough(YearMonth through) =>
      work.run(() async {
        var expenseCount = 0;
        var incomeCount = 0;
        final expenseSources = <YearMonth, Set<int?>>{};
        final incomeSources = <YearMonth, Set<int?>>{};
        for (final template in await recurring.getTemplates()) {
          final projected = engine.generate(
            template: template,
            versions: await recurring.getVersions(template.id),
            through: through,
          );
          for (final expense in projected.expenses) {
            final sources = expenseSources[expense.month] ??= {
              for (final row in await expenses.getForMonth(expense.month))
                row.sourceTemplateId,
            };
            if (sources.add(expense.sourceTemplateId)) {
              await expenses.save(expense);
              expenseCount++;
            }
          }
          for (final entry in projected.income) {
            final sources = incomeSources[entry.month] ??= {
              for (final row in await income.getForMonth(entry.month))
                row.sourceTemplateId,
            };
            if (sources.add(entry.sourceTemplateId)) {
              await income.save(entry);
              incomeCount++;
            }
          }
        }
        return GenerationResult(
          expensesCreated: expenseCount,
          incomeCreated: incomeCount,
        );
      });
}
