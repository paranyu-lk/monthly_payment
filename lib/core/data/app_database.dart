import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/financial_records.dart';
import 'legacy_categories.dart';

part 'app_database.g.dart';

typedef LegacyCategoryLoader = Future<List<CategoryRecord>> Function();

@DriftDatabase(include: {'schema.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor, {this.legacyCategories});

  AppDatabase.open({
    Future<Directory> Function() directory = getApplicationSupportDirectory,
    Future<Directory> Function() temporaryDirectory = getTemporaryDirectory,
  }) : legacyCategories = (() async => readLegacyCategories(
         p.join((await directory()).path, 'monthly_payment.sqlite'),
       )),
       super(
         driftDatabase(
           name: 'worksheet_calculator',
           native: DriftNativeOptions(
             databaseDirectory: directory,
             tempDirectoryPath: () async => (await temporaryDirectory()).path,
           ),
         ),
       );

  final LegacyCategoryLoader? legacyCategories;
  Future<void>? _initializing;

  /// Registers all worksheet tables before requesting a transactionally read
  /// snapshot. A constant query is an invalidation signal, never display data.
  Stream<void> watchWorksheetChanges() async* {
    await ready();
    yield* customSelect(
      'SELECT 1 AS changed',
      readsFrom: {categories, incomeItems, expenseItems},
    ).watch().map((_) {});
  }

  /// Repositories and unit of work await this before any worksheet access.
  /// Failure is retryable; the marker and all imported categories commit together.
  Future<void> ready() =>
      _initializing ??= _initialize().onError((Object error, StackTrace stack) {
        _initializing = null;
        Error.throwWithStackTrace(error, stack);
      });

  Future<void> _initialize() => transaction(() async {
    final integrity = await customSelect('PRAGMA quick_check').get();
    if (integrity.any((row) => row.data.values.single != 'ok') ||
        (await customSelect('PRAGMA foreign_key_check').get()).isNotEmpty) {
      throw StateError(
        'Worksheet integrity check failed. Saved data is preserved.',
      );
    }
    if ((await select(worksheetInitialization).get()).isNotEmpty) return;
    final populated =
        (await select(categories).get()).isNotEmpty ||
        (await select(incomeItems).get()).isNotEmpty ||
        (await select(expenseItems).get()).isNotEmpty;
    if (!populated) {
      final legacy = await legacyCategories?.call() ?? <CategoryRecord>[];
      final byId = <int, CategoryRecord>{};
      for (final row in legacy) {
        if (row.id <= 0 ||
            row.name.trim().isEmpty ||
            byId.containsKey(row.id)) {
          throw StateError('Invalid legacy categories.');
        }
        byId[row.id] = row;
      }
      for (final row in legacy) {
        if (row.parentId != null && byId[row.parentId]?.isRoot != true) {
          throw StateError('Invalid legacy category ownership.');
        }
      }
      for (final row in [
        ...legacy.where((r) => r.isRoot),
        ...legacy.where((r) => !r.isRoot),
      ]) {
        await into(categories).insert(
          CategoriesCompanion.insert(
            id: Value(row.id),
            name: row.name,
            parentId: Value(row.parentId),
          ),
        );
      }
    }
    await into(worksheetInitialization)
        .insert(const WorksheetInitializationCompanion(id: Value(1)));
  });

  @override
  int get schemaVersion => 1;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      throw UnsupportedError('Unsupported worksheet migration: $from -> $to');
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA busy_timeout = 5000');
    },
  );
}
