import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/financial_repositories.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/money.dart';

AppDatabase memoryDatabase({LegacyCategoryLoader? legacyCategories}) =>
    AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
      legacyCategories: legacyCategories,
    );

final class DatabaseFixture {
  DatabaseFixture(this.db)
    : categories = DriftCategoryRepository(db),
      expenses = DriftExpenseRepository(db),
      income = DriftIncomeRepository(db),
      work = DriftUnitOfWork(db);
  final AppDatabase db;
  final DriftCategoryRepository categories;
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

  ExpenseItem expense({
    int? id,
    Money? amount,
    int? categoryId,
    int? subcategoryId,
    ExpenseType type = ExpenseType.regular,
    int? monthsRemaining,
  }) => ExpenseItem(
    id: id,
    name: 'อาหาร',
    amount: amount ?? Money.parse('1500.25'),
    type: type,
    categoryId: categoryId ?? root,
    subcategoryId: subcategoryId,
    monthsRemaining: monthsRemaining,
    notes: 'หมายเหตุ 🍜',
  );
  IncomeItem incomeRecord({int? id, Money? amount}) => IncomeItem(
    id: id,
    name: 'เงินเดือน',
    amount: amount ?? Money.parse('30000.10'),
    notes: 'รายรับ',
  );
}
