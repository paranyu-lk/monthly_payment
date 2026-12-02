import '../../../core/domain/financial_records.dart';
import '../domain/worksheet_summary.dart';

final class WorksheetService {
  const WorksheetService({
    required this.categories,
    required this.income,
    required this.expenses,
    required this.work,
  });
  final CategoryRepository categories;
  final IncomeRepository income;
  final ExpenseRepository expenses;
  final UnitOfWork work;

  Future<WorksheetSummary> summary() => work.run(
    () async => WorksheetSummary.calculate(
      categories: await categories.getAll(),
      income: await income.getAll(),
      expenses: await expenses.getAll(),
    ),
  );
  Future<int> saveIncome(IncomeItem item) => work.run(() => income.save(item));
  Future<int> saveExpense(ExpenseItem item) =>
      work.run(() => expenses.save(item));
  Future<void> deleteIncome(int id) => work.run(() => income.delete(id));
  Future<void> deleteExpense(int id) => work.run(() => expenses.delete(id));
}
