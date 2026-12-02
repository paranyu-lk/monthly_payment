import 'dart:io';
import 'dart:math' as math;

import 'package:path/path.dart' as p;

final class CoverageTotals {
  const CoverageTotals(this.hit, this.found);

  final int hit;
  final int found;

  bool meets(int percent) => found > 0 && hit * 100 >= found * percent;
  String get percentage =>
      found == 0 ? 'n/a' : (hit * 100 / found).toStringAsFixed(2);
}

final class CoverageResult {
  const CoverageResult(this.all, this.critical, this.missingSources);

  final CoverageTotals all;
  final CoverageTotals critical;
  final List<String> missingSources;

  bool get passed =>
      missingSources.isEmpty && all.meets(85) && critical.meets(95);

  String get summary => [
    'Handwritten lib: ${all.hit}/${all.found} lines (${all.percentage}%; required 85%)',
    'Domain/application: ${critical.hit}/${critical.found} lines (${critical.percentage}%; required 95%)',
    if (missingSources.isNotEmpty)
      'FAIL: sources missing executable coverage records: ${missingSources.join(', ')}',
  ].join('\n');
}

bool _isGenerated(File file) =>
    file.path.endsWith('.g.dart') &&
    file
        .readAsLinesSync()
        .take(5)
        .contains('// GENERATED CODE - DO NOT MODIFY BY HAND');

/// Fails closed when any handwritten source is absent: an unimported file must
/// never silently shrink the denominator. Counts unique DA lines, not LF/LH.
CoverageResult evaluateCoverage(Directory root, String lcov) {
  final rootPath = p.normalize(p.absolute(root.path));
  final sources = <String, File>{
    for (final entity in Directory(
      p.join(rootPath, 'lib'),
    ).listSync(recursive: true, followLinks: false))
      if (entity is File &&
          entity.path.endsWith('.dart') &&
          !_isGenerated(entity))
        p.relative(entity.path, from: rootPath): entity,
  };
  if (sources.isEmpty) {
    throw const FormatException('No handwritten production Dart sources');
  }

  final records = <String, Map<int, int>>{};
  String? source;
  for (final line in lcov.split('\n').map((line) => line.trim())) {
    if (line.startsWith('SF:')) {
      if (source != null) {
        throw const FormatException('Unterminated LCOV record');
      }
      final raw = line.substring(3);
      final path = raw.startsWith('file:') ? Uri.parse(raw).toFilePath() : raw;
      source = p.relative(
        p.normalize(p.isAbsolute(path) ? path : p.join(rootPath, path)),
        from: rootPath,
      );
      records.putIfAbsent(source, () => {});
    } else if (line.startsWith('DA:')) {
      if (source == null) throw const FormatException('DA without source');
      final parts = line.substring(3).split(',');
      final number = int.tryParse(parts[0]);
      final hits = parts.length < 2 ? null : int.tryParse(parts[1]);
      if (number == null || number <= 0 || hits == null || hits < 0) {
        throw FormatException('Invalid LCOV line: $line');
      }
      if (sources.containsKey(source) &&
          number > sources[source]!.readAsLinesSync().length) {
        throw FormatException('Coverage line outside source: $source:$number');
      }
      records[source]![number] = math.max(records[source]![number] ?? 0, hits);
    } else if (line == 'end_of_record') {
      if (source == null) {
        throw const FormatException('LCOV end without source');
      }
      source = null;
    }
  }
  if (source != null) throw const FormatException('Unterminated LCOV record');

  var allHit = 0;
  var allFound = 0;
  var criticalHit = 0;
  var criticalFound = 0;
  final missing = <String>[];
  for (final path in sources.keys) {
    final lines = records[path];
    if (lines == null || lines.isEmpty) {
      missing.add(path);
      continue;
    }
    final hit = lines.values.where((value) => value > 0).length;
    allHit += hit;
    allFound += lines.length;
    if (p
        .split(path)
        .any((part) => part == 'domain' || part == 'application')) {
      criticalHit += hit;
      criticalFound += lines.length;
    }
  }
  missing.sort();
  return CoverageResult(
    CoverageTotals(allHit, allFound),
    CoverageTotals(criticalHit, criticalFound),
    missing,
  );
}

void main(List<String> arguments) {
  try {
    final report = File(
      arguments.isEmpty ? 'coverage/lcov.info' : arguments.single,
    );
    final result = evaluateCoverage(
      Directory.current,
      report.readAsStringSync(),
    );
    stdout.writeln(result.summary);
    if (!result.passed) exitCode = 1;
  } on Object catch (error) {
    stderr.writeln('Coverage gate failed: $error');
    exitCode = 1;
  }
}
