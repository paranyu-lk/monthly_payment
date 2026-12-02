import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/worksheet/application/worksheet_service.dart';
import '../domain/financial_records.dart';
import 'app_database.dart';
import 'financial_repositories.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(() => unawaited(db.close()));
  return db;
});
final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => DriftCategoryRepository(ref.watch(databaseProvider)),
);
final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => DriftExpenseRepository(ref.watch(databaseProvider)),
);
final incomeRepositoryProvider = Provider<IncomeRepository>(
  (ref) => DriftIncomeRepository(ref.watch(databaseProvider)),
);
final unitOfWorkProvider = Provider<UnitOfWork>(
  (ref) => DriftUnitOfWork(ref.watch(databaseProvider)),
);
final worksheetServiceProvider = Provider<WorksheetService>(
  (ref) => WorksheetService(
    categories: ref.watch(categoryRepositoryProvider),
    income: ref.watch(incomeRepositoryProvider),
    expenses: ref.watch(expenseRepositoryProvider),
    work: ref.watch(unitOfWorkProvider),
  ),
);
