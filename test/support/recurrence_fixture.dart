import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:monthly_payment/features/recurring/application/plan_generation_service.dart';

import 'database_fixture.dart';

PlanGenerationService generationService(DatabaseFixture f) =>
    PlanGenerationService(
      recurring: f.recurring,
      expenses: f.expenses,
      income: f.income,
      work: f.work,
    );

/// Independent acceptance fixture: stored inputs, not engine-derived expected data.
Future<void> seedRecurrenceFixture(DatabaseFixture f) async {
  await f.seedCategories();
  for (final spec in [
    ('Rent', ExpenseKind.fixed, '8000', 31, null),
    ('Electricity', ExpenseKind.variable, '1500', null, null),
    ('Installment', ExpenseKind.installment, '2000', 31, 6),
  ]) {
    final id = await f.recurring.createTemplate(EntryKind.expense);
    await f.recurring.saveVersion(
      PlanVersion(
        templateId: id,
        kind: EntryKind.expense,
        fromMonth: YearMonth(2027, 1),
        name: spec.$1,
        amount: Money.parse(spec.$3),
        expenseKind: spec.$2,
        categoryId: f.root,
        subcategoryId: f.child,
        dueDay: spec.$4,
        installmentCount: spec.$5,
        notes: 'บันทึกเดิม 🍜',
      ),
    );
  }
  final salary = await f.recurring.createTemplate(EntryKind.income);
  await f.recurring.saveVersion(
    PlanVersion(
      templateId: salary,
      kind: EntryKind.income,
      fromMonth: YearMonth(2027, 1),
      name: 'Salary',
      amount: Money.parse('30000'),
    ),
  );
  await f.income.save(
    IncomeRecord(
      month: YearMonth(2027, 1),
      name: 'Bonus',
      amount: Money.parse('2000'),
    ),
  );
  for (final kind in [ExpenseKind.fixed, ExpenseKind.variable]) {
    await f.expenses.save(
      ExpenseRecord(
        month: YearMonth(2027, 3),
        name: 'One-off ${kind.name}',
        kind: kind,
        planned: Money.parse('500'),
        categoryId: f.root,
      ),
    );
  }
}

Future<void> expectRecurrenceFixture(DatabaseFixture f) async {
  final categories = await f.categories.getAll();
  final root = categories.singleWhere((c) => c.name == 'อาหาร').id;
  final child = categories.singleWhere((c) => c.name == 'อาหารทั่วไป').id;
  final installments = <ExpenseRecord>[];
  for (var offset = 0; offset <= 12; offset++) {
    final month = YearMonth(2027, 1).addMonths(offset);
    final rows = await f.expenses.getForMonth(month);
    expect(
      rows.where((e) => e.sourceTemplateId != null),
      hasLength(offset < 6 ? 3 : 2),
    );
    expect(
      rows.where((e) => e.sourceTemplateId == null),
      hasLength(offset == 2 ? 2 : 0),
    );
    final rent = rows.singleWhere((e) => e.name == 'Rent');
    expect(rent.planned, Money.parse('8000'));
    expect(rent.dueOn, LocalDate(month.year, month.month, month.daysInMonth));
    expect(rent.categoryId, root);
    expect(rent.subcategoryId, child);
    expect(rent.notes, 'บันทึกเดิม 🍜');
    final electricity = rows.singleWhere((e) => e.name == 'Electricity');
    expect(electricity.planned, Money.parse('1500'));
    expect(electricity.actual, isNull);
    expect(electricity.isEstimate, isTrue);
    expect(electricity.dueOn, isNull);
    installments.addAll(rows.where((e) => e.kind == ExpenseKind.installment));
    final income = await f.income.getForMonth(month);
    expect(
      income.fold(Money.zero, (sum, e) => sum + e.amount),
      Money.parse(offset == 0 ? '32000' : '30000'),
    );
    expect(income.where((e) => e.sourceTemplateId != null), hasLength(1));
  }
  expect(installments.map((e) => e.installmentNumber), [1, 2, 3, 4, 5, 6]);
  expect(
    installments.fold(Money.zero, (sum, e) => sum + e.planned),
    Money.parse('12000'),
  );
  expect(await f.expenses.getForMonth(YearMonth(2026, 12)), isEmpty);
  expect(await f.expenses.getForMonth(YearMonth(2028, 2)), isEmpty);
  expect(await f.income.getForMonth(YearMonth(2028, 2)), isEmpty);
}
