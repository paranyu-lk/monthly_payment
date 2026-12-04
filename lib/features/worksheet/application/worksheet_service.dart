import '../../../core/domain/financial_records.dart';
import '../../categories/domain/category_rules.dart';
import '../../expenses/domain/expense_validation.dart';
import '../domain/worksheet_summary.dart';
import '../domain/worksheet_snapshot.dart';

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

  Future<WorksheetSnapshot> snapshot() => work.run(
    () async => WorksheetSnapshot(
      categories: await categories.getAll(),
      income: await income.getAll(),
      expenses: await expenses.getAll(),
    ),
  );
  Future<WorksheetSummary> summary() async => (await snapshot()).summary;
  Future<int> saveIncome(IncomeItem item) => work.run(() => income.save(item));
  Future<int> saveExpense(ExpenseItem item) => work.run(() async {
    final current = await categories.getAll();
    final selection = CategorySelection(
      categoryId: item.categoryId,
      subcategoryId: item.subcategoryId,
    );
    if (selection.rootError(current) != null) {
      throw const ExpenseCategoryFailure(ExpenseCategoryField.main);
    }
    if (selection.childError(current) != null) {
      throw const ExpenseCategoryFailure(ExpenseCategoryField.child);
    }
    return expenses.save(item);
  });
  Future<void> deleteIncome(int id) => work.run(() => income.delete(id));
  Future<void> deleteExpense(int id) => work.run(() => expenses.delete(id));
}
