import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/database_providers.dart';
import '../../../core/domain/financial_records.dart';
import 'category_service.dart';

final categoriesProvider = StreamProvider.autoDispose<List<CategoryRecord>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchAll(),
  retry: (_, _) => null,
);

final categoryServiceProvider = Provider<CategoryService>(
  (ref) => CategoryService(
    ref.watch(categoryRepositoryProvider),
    ref.watch(unitOfWorkProvider),
  ),
);
