import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:monthly_payment/features/recurring/domain/recurrence_engine.dart';

PlanVersion revision({
  int? id = 2,
  int templateId = 1,
  EntryKind kind = EntryKind.expense,
  YearMonth? from,
  YearMonth? until,
  bool superseded = false,
  String name = 'Electricity ค่าไฟ',
  Money amount = const Money.fromSatang(200000),
  ExpenseKind? expenseKind = ExpenseKind.variable,
  int? category = 7,
  int? child = 8,
  int? day = 31,
  int? count,
}) => PlanVersion(
  id: id,
  templateId: templateId,
  kind: kind,
  fromMonth: from ?? YearMonth(2027, 1),
  untilMonth: until,
  isSuperseded: superseded,
  name: name,
  amount: amount,
  expenseKind: expenseKind,
  categoryId: category,
  subcategoryId: child,
  dueDay: day,
  installmentCount: count,
  notes: 'Keep Unicode หมายเหตุ 🍜',
);

void main() {
  const engine = RecurrenceEngine();
  const template = PlanTemplate(id: 1, kind: EntryKind.expense);
  GeneratedOccurrences generate(
    List<PlanVersion> versions, {
    YearMonth? through,
    PlanTemplate source = template,
  }) => engine.generate(
    template: source,
    versions: versions,
    through: through ?? YearMonth(2028, 1),
  );

  test('AC10 six installments include start month, total THB 12000 and stop before July', () {
    final rows = generate([
      revision(expenseKind: ExpenseKind.installment, count: 6),
    ]).expenses;
    expect(rows.map((e) => e.month), [
      for (var m = 1; m <= 6; m++) YearMonth(2027, m),
    ]);
    expect(rows.map((e) => e.installmentNumber), [1, 2, 3, 4, 5, 6]);
    expect(rows.map((e) => e.installmentCount).toSet(), {6});
    expect(
      rows.fold(Money.zero, (sum, e) => sum + e.effectiveAmount),
      Money.parse('12000'),
    );
    for (final row in rows) {
      expect(row.id, isNull);
      expect(row.sourceTemplateId, 1);
      expect(row.sourceVersionId, 2);
      expect(row.name, 'Electricity ค่าไฟ');
      expect(row.notes, 'Keep Unicode หมายเหตุ 🍜');
      expect(row.categoryId, 7);
      expect(row.subcategoryId, 8);
      expect(row.isPaid, isFalse);
      expect(row.isEstimate, isFalse);
      expect(row.isOverride, isFalse);
      expect(row.isCancelled, isFalse);
      expect(row.actual, isNull);
    }
  });

  test(
    'AC15 fixed bills clamp day 31 and recover the original day after February',
    () {
      final rows = generate([
        revision(expenseKind: ExpenseKind.fixed),
      ], through: YearMonth(2027, 3)).expenses;
      expect(rows.map((e) => e.dueOn), [
        LocalDate(2027, 1, 31),
        LocalDate(2027, 2, 28),
        LocalDate(2027, 3, 31),
      ]);
      expect(rows.every((e) => !e.isEstimate), isTrue);
      expect(
        rows.every(
          (e) => e.installmentNumber == null && e.installmentCount == null,
        ),
        isTrue,
      );
    },
  );

  test('AC16 / AC17 day 29 leap year, day 30 short month, optional due date and zero estimates', () {
    for (final pair in [
      (29, LocalDate(2028, 2, 29)),
      (30, LocalDate(2028, 2, 29)),
      (31, LocalDate(2028, 2, 29)),
    ]) {
      expect(
        generate([
          revision(from: YearMonth(2028, 2), day: pair.$1),
        ], through: YearMonth(2028, 2)).expenses.single.dueOn,
        pair.$2,
      );
    }
    final row = generate([
      revision(day: null, child: null, amount: Money.zero),
    ], through: YearMonth(2027, 1)).expenses.single;
    expect(row.dueOn, isNull);
    expect(row.subcategoryId, isNull);
    expect(row.isEstimate, isTrue);
    expect(row.planned, Money.zero);
    expect(row.actual, isNull);
  });

  test('FR02 salary creates income snapshots without received date or expense fields', () {
    final rows = generate([
      revision(
        kind: EntryKind.income,
        expenseKind: null,
        category: null,
        child: null,
        day: null,
      ),
    ], source: const PlanTemplate(id: 1, kind: EntryKind.income));
    expect(rows.expenses, isEmpty);
    expect(rows.income, hasLength(13));
    final row = rows.income.last;
    expect(row.month, YearMonth(2028, 1));
    expect(row.sourceTemplateId, 1);
    expect(row.sourceVersionId, 2);
    expect(row.name, 'Electricity ค่าไฟ');
    expect(row.amount, Money.parse('2000'));
    expect(row.notes, 'Keep Unicode หมายเหตุ 🍜');
    expect(row.receivedOn, isNull);
    expect(row.id, isNull);
    expect(row.isCancelled, isFalse);
    expect(row.isOverride, isFalse);
    expect(() => rows.income.clear(), throwsUnsupportedError);
    expect(
      () => rows.expenses.add(generate([revision()]).expenses.first),
      throwsUnsupportedError,
    );
  });

  test('FR07 unsorted revisions use exclusive ends, gaps and ignore superseded schedules', () {
    final rows = generate([
      revision(
        id: 4,
        from: YearMonth(2027, 4),
        until: YearMonth(2027, 6),
        amount: Money.zero,
      ),
      revision(id: 3, from: YearMonth(2027, 1), superseded: true),
      revision(until: YearMonth(2027, 3)),
    ]).expenses;
    expect(rows.map((e) => e.month), [
      YearMonth(2027, 1),
      YearMonth(2027, 2),
      YearMonth(2027, 4),
      YearMonth(2027, 5),
    ]);
    expect(rows.map((e) => e.sourceVersionId), [2, 2, 4, 4]);
    expect(rows.last.planned, Money.zero);
  });

  test('FR07 installment revision count starts at its own effective month', () {
    final rows = generate([
      revision(
        until: YearMonth(2027, 4),
        expenseKind: ExpenseKind.installment,
        count: 6,
      ),
      revision(
        id: 3,
        from: YearMonth(2027, 4),
        expenseKind: ExpenseKind.installment,
        count: 2,
      ),
    ]).expenses;
    expect(rows.map((e) => e.installmentNumber), [1, 2, 3, 1, 2]);
    expect(rows.last.month, YearMonth(2027, 5));
  });

  test('AC14 stopped month is exclusive for expense and salary; stop before start is empty', () {
    final stopped = PlanTemplate(
      id: 1,
      kind: EntryKind.expense,
      stoppedFrom: YearMonth(2027, 3),
    );
    expect(generate([revision()], source: stopped).expenses, hasLength(2));
    expect(
      generate([revision(from: YearMonth(2027, 4))], source: stopped).expenses,
      isEmpty,
    );
    final salary = revision(
      kind: EntryKind.income,
      expenseKind: null,
      category: null,
      child: null,
      day: null,
    );
    expect(
      generate(
        [salary],
        source: PlanTemplate(
          id: 1,
          kind: EntryKind.income,
          stoppedFrom: YearMonth(2027, 2),
        ),
      ).income,
      hasLength(1),
    );
  });

  test('RG04 no active version or target before start produces no rows; calendar endpoints do not overflow', () {
    expect(generate([]).expenses, isEmpty);
    expect(generate([revision(superseded: true)]).expenses, isEmpty);
    expect(
      generate([revision()], through: YearMonth(2026, 12)).expenses,
      isEmpty,
    );
    for (final month in [YearMonth(1, 1), YearMonth(9999, 12)]) {
      final row = generate([
        revision(
          from: month,
          expenseKind: ExpenseKind.installment,
          count: 9223372036854775807,
        ),
      ], through: month).expenses.single;
      expect(row.month, month);
      expect(row.installmentNumber, 1);
    }
  });

  test(
    'AC25 malformed or unsaved revisions are rejected before projection',
    () {
      for (final invalid in [
        revision(id: null),
        revision(templateId: 99),
        revision(kind: EntryKind.income),
        revision(name: '  '),
        revision(amount: const Money.fromSatang(-1)),
        revision(until: YearMonth(2027, 1)),
        revision(until: YearMonth(2026, 12)),
        revision(expenseKind: null),
        revision(category: null),
        revision(day: 0),
        revision(day: 32),
        revision(count: 2),
        revision(expenseKind: ExpenseKind.installment),
        revision(expenseKind: ExpenseKind.installment, count: 0),
        revision(expenseKind: ExpenseKind.installment, count: -1),
      ]) {
        expect(() => generate([invalid]), throwsArgumentError);
      }
      for (final invalid in [
        revision(kind: EntryKind.income),
        revision(kind: EntryKind.income, expenseKind: null),
        revision(kind: EntryKind.income, expenseKind: null, category: null),
        revision(
          kind: EntryKind.income,
          expenseKind: null,
          category: null,
          child: null,
        ),
        revision(
          kind: EntryKind.income,
          expenseKind: null,
          category: null,
          child: null,
          day: null,
          count: 1,
        ),
      ]) {
        expect(
          () => generate([
            invalid,
          ], source: const PlanTemplate(id: 1, kind: EntryKind.income)),
          throwsArgumentError,
        );
      }
    },
  );

  test(
    'RG04 overlapping active intervals fail instead of projecting duplicates',
    () {
      for (final until in [null, YearMonth(2027, 5)]) {
        expect(
          () => generate([
            revision(until: until),
            revision(id: 3, from: YearMonth(2027, 4)),
          ]),
          throwsStateError,
        );
      }
      expect(
        generate([
          revision(until: YearMonth(2027, 4)),
          revision(id: 3, from: YearMonth(2027, 4)),
        ]).expenses,
        hasLength(13),
      );
    },
  );

  ExpenseRecord bill({
    LocalDate? due,
    LocalDate? paid,
    bool cancelled = false,
    YearMonth? month,
  }) => ExpenseRecord(
    month: month ?? YearMonth(2027, 1),
    name: 'Bill',
    kind: ExpenseKind.fixed,
    planned: Money.zero,
    actual: paid == null ? null : Money.zero,
    categoryId: 7,
    dueOn: due,
    paidOn: paid,
    isCancelled: cancelled,
  );

  test(
    'AC17 / RG07 no-due bills become overdue only after calendar month-end',
    () {
      for (final month in [
        YearMonth(2027, 1),
        YearMonth(2027, 2),
        YearMonth(2028, 2),
        YearMonth(2027, 12),
      ]) {
        final row = bill(month: month);
        expect(isOverdue(row, LocalDate(month.year, month.month, 1)), isFalse);
        expect(
          isOverdue(row, LocalDate(month.year, month.month, month.daysInMonth)),
          isFalse,
        );
        final next = month.addMonths(1);
        expect(isOverdue(row, LocalDate(next.year, next.month, 1)), isTrue);
        expect(row.month, month);
      }
    },
  );

  test('RG07 paid/cancelled are not overdue; due today is not late and dates remain local calendar values', () {
    final row = bill(due: LocalDate(2027, 1, 15));
    expect(isOverdue(row, LocalDate(2027, 1, 14)), isFalse);
    expect(isOverdue(row, LocalDate(2027, 1, 15)), isFalse);
    expect(isOverdue(row, LocalDate(2027, 1, 16)), isTrue);
    expect(isOverdue(row, LocalDate(2028, 1, 1)), isTrue);
    expect(
      isOverdue(bill(paid: LocalDate(2027, 2, 1)), LocalDate(2027, 3, 1)),
      isFalse,
    );
    expect(isOverdue(bill(cancelled: true), LocalDate(2027, 3, 1)), isFalse);
  });
}
