import 'dart:io';

import 'package:path/path.dart' as p;

/// Byte comparisons deliberately catch changed constraints as well as columns.
List<String> changedArtifacts(
  Map<String, String> expected,
  Map<String, String> actual,
) {
  final paths = {...expected.keys, ...actual.keys};
  return (paths
      .where(
        (path) =>
            !expected.containsKey(path) ||
            !actual.containsKey(path) ||
            expected[path] != actual[path],
      )
      .toList()
    ..sort());
}

Map<String, String> readArtifacts(Directory root) => {
  for (final file in root.listSync(recursive: true).whereType<File>())
    p.relative(file.path, from: root.path): file.readAsStringSync(),
};

Future<void> main() async {
  final temp = Directory.systemTemp.createTempSync(
    'monthly_payment_schema_check_',
  );
  try {
    Future<void> run(List<String> arguments) async {
      final process = await Process.start(Platform.resolvedExecutable, [
        'run',
        'drift_dev',
        ...arguments,
      ], mode: ProcessStartMode.inheritStdio);
      if (await process.exitCode != 0) throw StateError('drift_dev failed');
    }

    final dump = Directory(p.join(temp.path, 'snapshot'));
    await run(['schema', 'dump', 'lib/core/data/app_database.dart', dump.path]);
    final freshSnapshot = readArtifacts(dump);
    final committedSnapshots = readArtifacts(
      Directory('drift_schemas/worksheet'),
    );
    final currentCommitted = <String, String>{
      for (final path in freshSnapshot.keys)
        if (committedSnapshots.containsKey(path))
          path: committedSnapshots[path]!,
    };
    final changes = changedArtifacts(currentCommitted, freshSnapshot);
    if (changes.isNotEmpty) {
      throw StateError(
        'Schema snapshot missing/stale: ${changes.join(', ')}. For a released schema, bump schemaVersion and add a preserving migration; never overwrite historical snapshots.',
      );
    }
    final helpers = Directory(p.join(temp.path, 'helpers'));
    await run([
      'schema',
      'generate',
      '--data-classes',
      '--companions',
      'drift_schemas/worksheet',
      helpers.path,
    ]);
    final helperChanges = changedArtifacts(
      readArtifacts(Directory('test/drift/generated')),
      readArtifacts(helpers),
    );
    if (helperChanges.isNotEmpty) {
      throw StateError(
        'Schema helpers missing/stale: ${helperChanges.join(', ')}',
      );
    }
    final legacyHelpers = Directory(p.join(temp.path, 'legacy_helpers'));
    await run([
      'schema',
      'generate',
      '--data-classes',
      '--companions',
      'drift_schemas/legacy',
      legacyHelpers.path,
    ]);
    final legacyChanges = changedArtifacts(
      readArtifacts(Directory('test/drift/legacy')),
      readArtifacts(legacyHelpers),
    );
    if (legacyChanges.isNotEmpty) {
      throw StateError(
        'Legacy schema helpers missing/stale: ${legacyChanges.join(', ')}',
      );
    }
    stdout.writeln(
      'Worksheet schema/source/helpers and frozen legacy helpers: consistent',
    );
  } on Object catch (error) {
    stderr.writeln('Schema check failed: $error');
    exitCode = 1;
  } finally {
    temp.deleteSync(recursive: true);
  }
}
