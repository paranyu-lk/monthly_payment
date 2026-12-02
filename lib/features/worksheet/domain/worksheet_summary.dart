import '../../../core/domain/financial_records.dart';
import '../../../core/domain/money.dart';

final class WorksheetSummary {
  WorksheetSummary._(
    this.income,
    this.expenses,
    Map<int, Money> main,
    Map<int, Money> child,
  ) : balance = income - expenses,
      mainTotals = Map.unmodifiable(main),
      subcategoryTotals = Map.unmodifiable(child);
  final Money income;
  final Money expenses;
  final Money balance;
  final Map<int, Money> mainTotals;
  final Map<int, Money> subcategoryTotals;

  factory WorksheetSummary.calculate({
    required List<CategoryRecord> categories,
    required List<IncomeItem> income,
    required List<ExpenseItem> expenses,
  }) {
    final byId = <int, CategoryRecord>{};
    for (final c in categories) {
      if (c.id <= 0 || c.name.trim().isEmpty || byId.containsKey(c.id)) {
        throw ArgumentError('Invalid or duplicate category.');
      }
      byId[c.id] = c;
    }
    for (final c in categories) {
      if (c.parentId != null && byId[c.parentId]?.isRoot != true) {
        throw ArgumentError(
          'Category parent must be an existing main category.',
        );
      }
    }
    final main = {
      for (final c in categories)
        if (c.isRoot) c.id: Money.zero,
    };
    final child = {
      for (final c in categories)
        if (!c.isRoot) c.id: Money.zero,
    };
    final incomeIds = <int>{};
    final expenseIds = <int>{};
    var totalIncome = Money.zero;
    var totalExpenses = Money.zero;
    for (final item in income) {
      if (item.id != null && !incomeIds.add(item.id!)) {
        throw ArgumentError('Duplicate income identity.');
      }
      totalIncome = totalIncome + item.amount;
    }
    for (final item in expenses) {
      if (item.id != null && !expenseIds.add(item.id!)) {
        throw ArgumentError('Duplicate expense identity.');
      }
      if (byId[item.categoryId]?.isRoot != true ||
          (item.subcategoryId != null &&
              byId[item.subcategoryId]?.parentId != item.categoryId)) {
        throw ArgumentError(
          'Choose a valid main category and matching subcategory.',
        );
      }
      final amount = item.contribution;
      totalExpenses = totalExpenses + amount;
      main[item.categoryId] = main[item.categoryId]! + amount;
      if (item.subcategoryId != null) {
        child[item.subcategoryId!] = child[item.subcategoryId!]! + amount;
      }
    }
    return WorksheetSummary._(totalIncome, totalExpenses, main, child);
  }
}
