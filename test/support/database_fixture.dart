import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/financial_repositories.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';

AppDatabase memoryDatabase() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

final class DatabaseFixture {
  DatabaseFixture(this.db)
    : categories = DriftCategoryRepository(db),
      recurring = DriftRecurringRepository(db),
      expenses = DriftExpenseRepository(db),
      income = DriftIncomeRepository(db),
      work = DriftUnitOfWork(db);

  final AppDatabase db;
  final DriftCategoryRepository categories;
  final DriftRecurringRepository recurring;
  final DriftExpenseRepository expenses;
  final DriftIncomeRepository income;
  final DriftUnitOfWork work;
  late int root;
  late int child;
  late int otherRoot;

  Future<void> seedCategories() async {
    root = await categories.create('อาหาร');
    child = await categories.create('อาหารทั่วไป', parentId: root);
    otherRoot = await categories.create('ที่อยู่อาศัย');
  }

  PlanVersion version({
    int? id,
    required int templateId,
    EntryKind kind = EntryKind.expense,
    YearMonth? from,
    YearMonth? until,
    bool superseded = false,
    ExpenseKind expenseKind = ExpenseKind.variable,
    int? installmentCount,
  }) => PlanVersion(
    id: id,
    templateId: templateId,
    kind: kind,
    fromMonth: from ?? YearMonth(2027, 1),
    untilMonth: until,
    isSuperseded: superseded,
    name: kind == EntryKind.income ? 'เงินเดือน' : 'อาหาร',
    amount: Money.parse('1500.25'),
    expenseKind: kind == EntryKind.expense ? expenseKind : null,
    categoryId: kind == EntryKind.expense ? root : null,
    subcategoryId: kind == EntryKind.expense ? child : null,
    dueDay: kind == EntryKind.expense ? 31 : null,
    installmentCount: installmentCount,
    notes: 'ต้นแบบ',
  );

  ExpenseRecord expense({
    int? id,
    int? templateId,
    int? versionId,
    YearMonth? month,
    ExpenseKind kind = ExpenseKind.variable,
    Money? planned,
    Money? actual,
    int? categoryId,
    int? subcategoryId,
    LocalDate? dueOn,
    LocalDate? paidOn,
    bool override = false,
    bool cancelled = false,
    int? installmentNumber,
    int? installmentCount,
  }) => ExpenseRecord(
    id: id,
    sourceTemplateId: templateId,
    sourceVersionId: versionId,
    month: month ?? YearMonth(2027, 1),
    name: 'อาหาร',
    kind: kind,
    planned: planned ?? Money.parse('1500.25'),
    actual: actual,
    categoryId: categoryId ?? root,
    subcategoryId: subcategoryId,
    dueOn: dueOn,
    paidOn: paidOn,
    isOverride: override,
    isCancelled: cancelled,
    installmentNumber: installmentNumber,
    installmentCount: installmentCount,
    notes: 'หมายเหตุ',
  );

  IncomeRecord incomeRecord({
    int? id,
    int? templateId,
    int? versionId,
    YearMonth? month,
    Money? amount,
    LocalDate? receivedOn,
    bool override = false,
    bool cancelled = false,
  }) => IncomeRecord(
    id: id,
    sourceTemplateId: templateId,
    sourceVersionId: versionId,
    month: month ?? YearMonth(2027, 1),
    name: 'เงินเดือน',
    amount: amount ?? Money.parse('30000.10'),
    receivedOn: receivedOn,
    isOverride: override,
    isCancelled: cancelled,
    notes: 'รายรับ',
  );
}
