import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/database_providers.dart';
import '../domain/worksheet_snapshot.dart';

final worksheetProvider = StreamProvider.autoDispose<WorksheetSnapshot>((ref) {
  final db = ref.watch(databaseProvider);
  final service = ref.watch(worksheetServiceProvider);
  return db.watchWorksheetChanges().asyncMap((_) => service.snapshot());
}, retry: (_, _) => null);
