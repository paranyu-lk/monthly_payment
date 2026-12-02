import 'dart:convert';

import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';

import 'database_fixture.dart';

Future<String> snapshot(AppDatabase db) async {
  final result = <String, Object?>{};
  for (final table in [
    'categories',
    'plan_templates',
    'plan_versions',
    'expense_entries',
    'income_entries',
  ]) {
    result[table] =
        (await db.customSelect('SELECT * FROM $table ORDER BY id').get())
            .map((row) => row.data)
            .toList();
  }
  return jsonEncode(result);
}

Future<void> populatePersistenceFixture(DatabaseFixture f) async {
  await f.seedCategories();
  final expenseTemplate = await f.recurring.createTemplate(EntryKind.expense);
  final salaryTemplate = await f.recurring.createTemplate(EntryKind.income);
  final original = await f.recurring.saveVersion(
    f.version(
      templateId: expenseTemplate,
      until: YearMonth(2027, 4),
      superseded: true,
    ),
  );
  final latest = await f.recurring.saveVersion(
    f.version(
      templateId: expenseTemplate,
      from: YearMonth(2027, 4),
      expenseKind: ExpenseKind.installment,
      installmentCount: 6,
    ),
  );
  final salaryVersion = await f.recurring.saveVersion(
    f.version(templateId: salaryTemplate, kind: EntryKind.income),
  );
  await f.expenses.save(
    f.expense(
      templateId: expenseTemplate,
      versionId: original,
      actual: Money.parse('1720'),
      paidOn: LocalDate(2027, 2, 1),
      dueOn: LocalDate(2027, 1, 31),
      subcategoryId: f.child,
      override: true,
    ),
  );
  await f.expenses.save(
    f.expense(
      templateId: expenseTemplate,
      versionId: original,
      month: YearMonth(2027, 2),
      cancelled: true,
      override: true,
    ),
  );
  await f.expenses.save(
    f.expense(
      templateId: expenseTemplate,
      versionId: original,
      month: YearMonth(2027, 3),
      dueOn: LocalDate(2027, 3, 31),
    ),
  );
  await f.expenses.save(
    f.expense(
      templateId: expenseTemplate,
      versionId: latest,
      month: YearMonth(2027, 4),
      kind: ExpenseKind.installment,
      installmentNumber: 1,
      installmentCount: 6,
    ),
  );
  await f.income.save(
    f.incomeRecord(
      templateId: salaryTemplate,
      versionId: salaryVersion,
      receivedOn: LocalDate(2027, 1, 25),
      override: true,
    ),
  );
  await f.income.save(
    f.incomeRecord(
      templateId: salaryTemplate,
      versionId: salaryVersion,
      month: YearMonth(2027, 2),
      cancelled: true,
    ),
  );
  await f.income.save(f.incomeRecord(amount: Money.zero));
  await f.expenses.save(
    f.expense(kind: ExpenseKind.fixed, planned: Money.parse('0.10')),
  );
  await f.expenses.save(
    f.expense(kind: ExpenseKind.fixed, planned: Money.parse('0.20')),
  );
  await f.recurring.setStoppedFrom(expenseTemplate, YearMonth(2027, 7));
  await f.categories.rename(f.child, 'อาหารรายเดือน');
}
