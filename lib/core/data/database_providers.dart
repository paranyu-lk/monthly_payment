import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/financial_records.dart';
import 'app_database.dart';
import 'financial_repositories.dart';

// Open lazily when data features need storage. The owning scope closes it.
final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.open();
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => DriftCategoryRepository(ref.watch(databaseProvider)),
);
final recurringRepositoryProvider = Provider<RecurringRepository>(
  (ref) => DriftRecurringRepository(ref.watch(databaseProvider)),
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
