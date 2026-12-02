import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

@DriftDatabase(include: {'schema.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  AppDatabase.open({
    Future<Directory> Function() directory = getApplicationSupportDirectory,
    Future<Directory> Function() temporaryDirectory = getTemporaryDirectory,
  }) : super(
         driftDatabase(
           name: 'monthly_payment',
           native: DriftNativeOptions(
             databaseDirectory: directory,
             tempDirectoryPath: () async => (await temporaryDirectory()).path,
           ),
         ),
       );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    // Version 1 is the first persisted schema. Never wipe unknown/newer data.
    onUpgrade: (migrator, from, to) async {
      throw UnsupportedError('Unsupported database migration: $from -> $to');
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Native Drift uses BEGIN IMMEDIATE. Let another background connection
      // finish its atomic generation batch instead of failing immediately.
      await customStatement('PRAGMA busy_timeout = 5000');
    },
  );
}
