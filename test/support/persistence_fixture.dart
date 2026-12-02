import 'dart:convert';

import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/features/worksheet/application/worksheet_service.dart';

import 'database_fixture.dart';

Future<String> snapshot(AppDatabase db) async {
  final values = <String, Object?>{};
  for (final table in [
    'categories',
    'income_items',
    'expense_items',
    'worksheet_initialization',
  ]) {
    values[table] =
        (await db.customSelect('SELECT * FROM $table ORDER BY id').get())
            .map((r) => r.data)
            .toList();
  }
  return jsonEncode(values);
}

WorksheetService worksheetService(DatabaseFixture f) => WorksheetService(
  categories: f.categories,
  income: f.income,
  expenses: f.expenses,
  work: f.work,
);

Future<void> populatePersistenceFixture(DatabaseFixture f) async {
  await f.seedCategories();
  for (final item in [
    IncomeItem(name: 'Salary', amount: Money.parse('30000')),
    IncomeItem(name: 'Extra income', amount: Money.parse('2000')),
  ]) {
    await f.income.save(item);
  }
  for (final item in [
    ExpenseItem(
      name: 'Rent',
      amount: Money.parse('8000'),
      type: ExpenseType.regular,
      categoryId: f.otherRoot,
    ),
    ExpenseItem(
      name: 'General food',
      amount: Money.parse('4000'),
      type: ExpenseType.regular,
      categoryId: f.root,
      subcategoryId: f.child,
    ),
    ExpenseItem(
      name: 'Large meals',
      amount: Money.parse('2000'),
      type: ExpenseType.regular,
      categoryId: f.root,
      subcategoryId: f.child,
    ),
    ExpenseItem(
      name: 'Phone',
      amount: Money.parse('2000'),
      type: ExpenseType.installment,
      categoryId: f.otherRoot,
      monthsRemaining: 6,
      notes: 'โทรศัพท์',
    ),
    ExpenseItem(
      name: 'Finished item',
      amount: Money.parse('1000'),
      type: ExpenseType.installment,
      categoryId: f.otherRoot,
      monthsRemaining: 0,
    ),
  ]) {
    await f.expenses.save(item);
  }
}
