import 'package:monthly_payment/core/domain/clock.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:monthly_payment/features/recurring/application/scoped_change_service.dart';
import 'package:monthly_payment/features/recurring/domain/scoped_change.dart';

import 'database_fixture.dart';
import 'recurrence_fixture.dart';

final class MutableClock implements Clock {
  MutableClock(this.date);
  LocalDate date;
  @override
  LocalDate today() => date;
}

final class ScopedFixture {
  ScopedFixture(this.f, this.templateId, this.versionId, this.kind, this.clock);
  final DatabaseFixture f;
  final int templateId;
  final int versionId;
  final EntryKind kind;
  final MutableClock clock;
  ScopedChangeService get service => ScopedChangeService(
    recurring: f.recurring,
    expenses: f.expenses,
    income: f.income,
    categories: f.categories,
    work: f.work,
    clock: clock,
  );

  static Future<ScopedFixture> seed(
    DatabaseFixture f, {
    EntryKind kind = EntryKind.expense,
    ExpenseKind expenseKind = ExpenseKind.variable,
    int? count,
    YearMonth? through,
  }) async {
    await f.seedCategories();
    final id = await f.recurring.createTemplate(kind);
    final v = await f.recurring.saveVersion(
      PlanVersion(
        templateId: id,
        kind: kind,
        fromMonth: YearMonth(2027, 1),
        name: kind == EntryKind.expense ? 'Bill ค่าไฟ' : 'Salary',
        amount: Money.parse('1500'),
        expenseKind: kind == EntryKind.expense ? expenseKind : null,
        categoryId: kind == EntryKind.expense ? f.root : null,
        subcategoryId: kind == EntryKind.expense ? f.child : null,
        dueDay: kind == EntryKind.expense ? 31 : null,
        installmentCount: count,
        notes: 'Original หมายเหตุ',
      ),
    );
    await generationService(f).ensureThrough(through ?? YearMonth(2027, 12));
    return ScopedFixture(f, id, v, kind, MutableClock(LocalDate(2027, 1, 15)));
  }

  PlanVersion revision(
    YearMonth month, {
    String amount = '8500',
    ExpenseKind expenseKind = ExpenseKind.variable,
    int? count,
  }) => PlanVersion(
    templateId: templateId,
    kind: kind,
    fromMonth: month,
    name: 'Revised ใหม่',
    amount: Money.parse(amount),
    expenseKind: kind == EntryKind.expense ? expenseKind : null,
    categoryId: kind == EntryKind.expense ? f.otherRoot : null,
    dueDay: kind == EntryKind.expense ? 29 : null,
    installmentCount: count,
    notes: 'Revised notes',
  );

  MonthlyEdit edit({
    String amount = '1700',
    Money? actual,
    LocalDate? due,
    LocalDate? received,
  }) => MonthlyEdit(
    name: 'Month only เฉพาะเดือน',
    amount: Money.parse(amount),
    actual: actual,
    categoryId: kind == EntryKind.expense ? f.root : null,
    subcategoryId: kind == EntryKind.expense ? f.child : null,
    dueOn: due,
    receivedOn: received,
    notes: 'Monthly override',
  );

  Future<ExpenseRecord> expense(int month) async =>
      (await f.expenses.getForTemplate(templateId))
          .singleWhere((e) => e.month == YearMonth(2027, month));
  Future<IncomeRecord> income(int month) async =>
      (await f.income.getForTemplate(templateId))
          .singleWhere((e) => e.month == YearMonth(2027, month));
  Future<RecurringState> state() async => RecurringState(
    template: (await f.recurring.getTemplate(templateId))!,
    versions: await f.recurring.getVersions(templateId),
    expenses: await f.expenses.getForTemplate(templateId),
    income: await f.income.getForTemplate(templateId),
    categories: await f.categories.getAll(),
  );
}
