import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/database_providers.dart';
import '../../../core/application/clock_provider.dart';
import 'plan_generation_service.dart';
import 'scoped_change_service.dart';

final planGenerationServiceProvider = Provider<PlanGenerationService>(
  (ref) => PlanGenerationService(
    recurring: ref.watch(recurringRepositoryProvider),
    expenses: ref.watch(expenseRepositoryProvider),
    income: ref.watch(incomeRepositoryProvider),
    work: ref.watch(unitOfWorkProvider),
  ),
);

final scopedChangeServiceProvider = Provider<ScopedChangeService>(
  (ref) => ScopedChangeService(
    recurring: ref.watch(recurringRepositoryProvider),
    expenses: ref.watch(expenseRepositoryProvider),
    income: ref.watch(incomeRepositoryProvider),
    categories: ref.watch(categoryRepositoryProvider),
    work: ref.watch(unitOfWorkProvider),
    clock: ref.watch(clockProvider),
  ),
);
