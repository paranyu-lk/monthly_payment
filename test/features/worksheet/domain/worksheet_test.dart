import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/features/worksheet/domain/worksheet_summary.dart';

void main() {
  const cats = [
    CategoryRecord(id: 1, name: 'Food'),
    CategoryRecord(id: 2, name: 'General', parentId: 1),
    CategoryRecord(id: 3, name: 'Housing'),
  ];
  IncomeItem income(String amount, {int? id}) => IncomeItem(
    id: id,
    name: ' Salary เงินเดือน ',
    amount: Money.parse(amount),
    notes: 'Notes 🍜',
  );
  ExpenseItem expense(
    String amount, {
    int? id,
    ExpenseType type = ExpenseType.regular,
    int? months,
    int category = 1,
    int? child,
  }) => ExpenseItem(
    id: id,
    name: ' Food อาหาร ',
    amount: Money.parse(amount),
    type: type,
    monthsRemaining: months,
    categoryId: category,
    subcategoryId: child,
    notes: 'Notes 🍜',
  );
  WorksheetSummary sum({
    List<IncomeItem> incomes = const [],
    List<ExpenseItem> expenses = const [],
    List<CategoryRecord> categories = cats,
  }) => WorksheetSummary.calculate(
    categories: categories,
    income: incomes,
    expenses: expenses,
  );

  test('WS-AC08 independent fixture sums each category once and ignores Completed contribution', () {
    final result = sum(
      incomes: [income('30000'), income('2000')],
      expenses: [
        expense('8000', category: 3),
        expense('4000', child: 2),
        expense('2000', child: 2),
        expense('2000', type: ExpenseType.installment, months: 6, category: 3),
        expense('1000', type: ExpenseType.installment, months: 0, category: 3),
      ],
    );
    expect(result.income, Money.parse('32000'));
    expect(result.expenses, Money.parse('16000'));
    expect(result.balance, Money.parse('16000'));
    expect(result.mainTotals, {
      1: Money.parse('6000'),
      3: Money.parse('10000'),
    });
    expect(result.subcategoryTotals, {2: Money.parse('6000')});
    expect(() => result.mainTotals.clear(), throwsUnsupportedError);
    expect(() => result.subcategoryTotals.clear(), throwsUnsupportedError);
  });
  test('WS-AC01 empty data has three zero totals without calendar or generated items', () {
    final result = sum(categories: []);
    expect(result.income, Money.zero);
    expect(result.expenses, Money.zero);
    expect(result.balance, Money.zero);
    expect(result.mainTotals, isEmpty);
  });
  test(
    'WS-AC04 / WS-AC07 months six to five changes remaining amount only',
    () {
      final six = expense('2000', type: ExpenseType.installment, months: 6);
      final five = expense('2000', type: ExpenseType.installment, months: 5);
      expect(six.remainingAmount, Money.parse('12000'));
      expect(five.remainingAmount, Money.parse('10000'));
      expect(sum(expenses: [six]).expenses, sum(expenses: [five]).expenses);
      expect(six.isCompleted, isFalse);
    },
  );
  test('WS-AC05 / WS-AC06 zero count retained as Completed and reactivates at three', () {
    final completed = expense(
      '2000',
      id: 8,
      type: ExpenseType.installment,
      months: 0,
      child: 2,
    );
    final active = expense(
      '2000',
      id: 8,
      type: ExpenseType.installment,
      months: 3,
      child: 2,
    );
    expect(completed.isCompleted, isTrue);
    expect(completed.remainingAmount, Money.zero);
    expect(sum(expenses: [completed]).mainTotals[1], Money.zero);
    expect(sum(expenses: [completed]).subcategoryTotals[2], Money.zero);
    expect(sum(expenses: [active]).expenses, Money.parse('2000'));
    expect(active.remainingAmount, Money.parse('6000'));
    expect(active.id, completed.id);
  });
  test('WS-AC09 direct root plus child totals equal global Expenses', () {
    final result = sum(
      expenses: [
        expense('4000', child: 2),
        expense('2000', child: 2),
        expense('500'),
      ],
    );
    expect(result.mainTotals[1], Money.parse('6500'));
    expect(result.subcategoryTotals[2], Money.parse('6000'));
    expect(result.expenses, Money.parse('6500'));
  });
  test('WS-AC11 Regular has no installment state and zero amount is valid', () {
    final r = expense('0');
    expect(r.monthsRemaining, isNull);
    expect(r.remainingAmount, isNull);
    expect(r.isCompleted, isFalse);
    expect(r.contribution, Money.zero);
    final i = expense('0', type: ExpenseType.installment, months: 6);
    expect(i.isCompleted, isFalse);
    expect(i.remainingAmount, Money.zero);
  });
  test('WS-AC13 / WS-AC14 negative balance and satang are exact', () {
    expect(
      sum(
        incomes: [income('10000')],
        expenses: [expense('12000')],
      ).balance.format(),
      '−2,000.00',
    );
    expect(
      sum(incomes: [income('0.10'), income('0.20')]).income.format(),
      '0.30',
    );
  });
  test('WS-AC15 / WS-AC17 names trimmed, Unicode notes retained, negative/blank input rejected', () {
    final row = income('1', id: 8);
    expect(row.id, 8);
    expect(row.name, 'Salary เงินเดือน');
    expect(row.notes, 'Notes 🍜');
    expect(expense('1', id: 9).name, 'Food อาหาร');
    expect(expense('1').notes, 'Notes 🍜');
    expect(
      () => IncomeItem(name: ' ', amount: Money.zero),
      throwsArgumentError,
    );
    expect(
      () => IncomeItem(name: 'x', amount: const Money.fromSatang(-1)),
      throwsArgumentError,
    );
    expect(
      () => ExpenseItem(
        name: 'x',
        amount: const Money.fromSatang(-1),
        type: ExpenseType.regular,
        categoryId: 1,
      ),
      throwsArgumentError,
    );
    for (final pair in [(0, null), (-1, null), (1, 0), (1, -1)]) {
      expect(
        () => ExpenseItem(
          name: 'x',
          amount: Money.zero,
          type: ExpenseType.regular,
          categoryId: pair.$1,
          subcategoryId: pair.$2,
        ),
        throwsArgumentError,
      );
    }
  });
  test(
    'WS-AC16 months parser validates whole non-negative counts and exact range',
    () {
      for (final text in [
        '',
        ' ',
        '-1',
        '1.5',
        '1e2',
        '+1',
        '1,000',
        '9223372036854775808',
      ]) {
        expect(() => parseRemainingMonths(text), throwsFormatException);
      }
      expect(parseRemainingMonths(' 0006 '), 6);
      expect(parseRemainingMonths('0'), 0);
      expect(parseRemainingMonths('9223372036854775807'), 9223372036854775807);
      expect(() => expense('1', months: 0), throwsArgumentError);
      for (final count in [null, -1]) {
        expect(
          () => expense('1', type: ExpenseType.installment, months: count),
          throwsArgumentError,
        );
      }
    },
  );
  test('WS-RG06 multiplication and sums reject overflow without wrapping', () {
    final max = Money.parse('92233720368547758.07');
    expect((max * 1), max);
    expect((max * 0), Money.zero);
    expect(() => max * 2, throwsRangeError);
    expect(() => max * -1, throwsArgumentError);
    expect((Money.parse('0.10') * 3).format(), '0.30');
    expect(
      () => expense(
        '92233720368547758.07',
        type: ExpenseType.installment,
        months: 2,
      ),
      throwsRangeError,
    );
    expect(
      () => sum(incomes: [income('92233720368547758.07'), income('0.01')]),
      throwsRangeError,
    );
    expect(
      () => sum(expenses: [expense('92233720368547758.07'), expense('0.01')]),
      throwsRangeError,
    );
    expect(
      expense(
        '92233720368547758.07',
        type: ExpenseType.installment,
        months: 0,
      ).contribution,
      Money.zero,
    );
  });
  test(
    'WS-AC17 pure aggregation rejects invalid category trees and ownership',
    () {
      for (final tree in [
        const [CategoryRecord(id: 0, name: 'x')],
        const [CategoryRecord(id: 1, name: ' ')],
        const [
          CategoryRecord(id: 1, name: 'x'),
          CategoryRecord(id: 1, name: 'y'),
        ],
        const [CategoryRecord(id: 2, name: 'x', parentId: 99)],
        const [
          CategoryRecord(id: 1, name: 'x'),
          CategoryRecord(id: 2, name: 'y', parentId: 1),
          CategoryRecord(id: 3, name: 'z', parentId: 2),
        ],
      ]) {
        expect(() => sum(categories: tree), throwsArgumentError);
      }
      for (final row in [
        expense('1', category: 99),
        expense('1', category: 2),
        expense('1', category: 3, child: 2),
        expense('1', child: 99),
      ]) {
        expect(() => sum(expenses: [row]), throwsArgumentError);
      }
    },
  );
  test('WS-RG04 duplicate persisted identities rejected while distinct unsaved rows count normally', () {
    expect(
      () => sum(incomes: [income('1', id: 1), income('1', id: 1)]),
      throwsArgumentError,
    );
    expect(
      () => sum(expenses: [expense('1', id: 1), expense('1', id: 1)]),
      throwsArgumentError,
    );
    expect(sum(incomes: [income('1'), income('1')]).income, Money.parse('2'));
  });
}
