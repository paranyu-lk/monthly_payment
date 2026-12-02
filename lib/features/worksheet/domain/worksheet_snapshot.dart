import '../../../core/domain/financial_records.dart';
import 'worksheet_summary.dart';

/// One immutable, transactionally read view for both totals and visible items.
final class WorksheetSnapshot {
  WorksheetSnapshot({
    required List<CategoryRecord> categories,
    required List<IncomeItem> income,
    required List<ExpenseItem> expenses,
  }) : categories = List.unmodifiable(categories),
       income = List.unmodifiable(income),
       expenses = List.unmodifiable(expenses),
       summary = WorksheetSummary.calculate(
         categories: categories,
         income: income,
         expenses: expenses,
       );
  final List<CategoryRecord> categories;
  final List<IncomeItem> income;
  final List<ExpenseItem> expenses;
  final WorksheetSummary summary;
}
