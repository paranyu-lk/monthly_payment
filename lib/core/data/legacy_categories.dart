import 'dart:io';
import 'dart:isolate';

import 'package:sqlite3/sqlite3.dart';

import '../domain/financial_records.dart';

/// Opens only the old file, read-only, on a worker isolate. Never creates or
/// migrates legacy storage, and never returns old financial rows as worksheet data.
Future<List<CategoryRecord>> readLegacyCategories(String path) =>
    Isolate.run(() => _read(path));

List<CategoryRecord> _read(String path) {
  final type = FileSystemEntity.typeSync(path);
  if (type == FileSystemEntityType.notFound) return [];
  if (type != FileSystemEntityType.file) {
    throw FileSystemException('Legacy storage must be a file.', path);
  }
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    db.execute('BEGIN');
    if (db.select('PRAGMA user_version').single.values.single != 1) {
      throw UnsupportedError(
        'Unsupported legacy database version. Original data is preserved.',
      );
    }
    if (db.select('PRAGMA quick_check').any((r) => r.values.single != 'ok') ||
        db.select('PRAGMA foreign_key_check').isNotEmpty) {
      throw StateError('Legacy database integrity check failed.');
    }
    final tables = db
        .select("SELECT name FROM sqlite_master WHERE type='table'")
        .map((r) => r['name'])
        .toSet();
    if (!tables.containsAll([
      'categories',
      'plan_templates',
      'plan_versions',
      'expense_entries',
      'income_entries',
    ])) {
      throw StateError('Unsupported legacy database schema.');
    }
    return [
      for (final row in db.select(
        'SELECT id, name, parent_id FROM categories ORDER BY id',
      ))
        CategoryRecord(
          id: row['id'] as int,
          name: row['name'] as String,
          parentId: row['parent_id'] as int?,
        ),
    ];
  } finally {
    db.close();
  }
}
