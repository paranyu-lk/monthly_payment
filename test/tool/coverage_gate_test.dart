import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/coverage_gate.dart';

void main() {
  late Directory root;

  void source(String path, {bool generated = false}) {
    File('${root.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '${generated ? '// GENERATED CODE - DO NOT MODIFY BY HAND\n' : ''}${List.generate(200, (i) => 'int value$i = $i;').join('\n')}\n',
      );
  }

  String record(String path, int found, int hit) =>
      'SF:$path\n${List.generate(found, (i) => 'DA:${i + 1},${i < hit ? 1 : 0}').join('\n')}\nend_of_record\n';

  setUp(() {
    root = Directory.systemTemp.createTempSync('monthly_payment_coverage_');
    source('lib/core/domain/money.dart');
    source('lib/app.dart');
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('RG17 exact 95% critical and 85% overall boundary passes', () {
    final result = evaluateCoverage(
      root,
      record('lib/core/domain/money.dart', 20, 19) +
          record('lib/app.dart', 80, 66),
    );
    expect(result.passed, isTrue);
    expect(result.critical.percentage, '95.00');
    expect(result.all.percentage, '85.00');
    expect(result.summary, contains('required 95%'));
    expect(result.summary, contains('required 85%'));
  });

  test('RG17 critical threshold fails despite high overall coverage', () {
    final result = evaluateCoverage(
      root,
      record('lib/core/domain/money.dart', 20, 18) +
          record('lib/app.dart', 80, 80),
    );
    expect(result.all.meets(85), isTrue);
    expect(result.passed, isFalse);
  });

  test('RG17 overall threshold fails despite passing critical coverage', () {
    final result = evaluateCoverage(
      root,
      record('lib/core/domain/money.dart', 20, 20) +
          record('lib/app.dart', 80, 64),
    );
    expect(result.critical.meets(95), isTrue);
    expect(result.all.percentage, '84.00');
    expect(result.passed, isFalse);
  });

  test('RG17 unimported source cannot disappear from the denominator', () {
    source('lib/features/income/application/save_income.dart');
    final result = evaluateCoverage(
      root,
      record('lib/core/domain/money.dart', 20, 20) +
          record('lib/app.dart', 80, 80),
    );
    expect(result.passed, isFalse);
    expect(result.missingSources, [
      'lib/features/income/application/save_income.dart',
    ]);
    expect(result.summary, contains('FAIL: sources missing'));
  });

  test(
    'RG17 bootstrap, UI and handwritten migration sources must be present',
    () {
      for (final path in [
        'lib/main.dart',
        'lib/features/income/presentation/form.dart',
        'lib/core/data/migrations.dart',
      ]) {
        source(path);
      }
      final result = evaluateCoverage(
        root,
        record('lib/core/domain/money.dart', 1, 1),
      );
      expect(result.passed, isFalse);
      expect(result.missingSources, hasLength(4));
    },
  );

  test(
    'RG17 generated exclusions require both suffix and generator header',
    () {
      source('lib/database.g.dart', generated: true);
      source('lib/handwritten.g.dart');
      source('lib/custom.dart', generated: true);
      final result = evaluateCoverage(
        root,
        record('lib/core/domain/money.dart', 20, 20) +
            record('lib/app.dart', 80, 80),
      );
      expect(result.missingSources, [
        'lib/custom.dart',
        'lib/handwritten.g.dart',
      ]);
      expect(result.passed, isFalse);
    },
  );

  test('RG17 valid generated file is excluded; test/dependency records never inflate totals', () {
    source('lib/database.g.dart', generated: true);
    final result = evaluateCoverage(
      root,
      record('lib/core/domain/money.dart', 20, 20) +
          record('lib/app.dart', 80, 80) +
          record('lib/database.g.dart', 100, 0) +
          record('test/example_test.dart', 100, 100) +
          record('/external/package/lib/a.dart', 100, 100),
    );
    expect(result.passed, isTrue);
    expect(result.all.found, 100);
  });

  test('RG17 counts application layer in the critical gate', () {
    source('lib/features/income/application/save.dart');
    final result = evaluateCoverage(
      root,
      record('lib/core/domain/money.dart', 20, 20) +
          record('lib/app.dart', 80, 80) +
          record('lib/features/income/application/save.dart', 20, 0),
    );
    expect(result.critical.found, 40);
    expect(result.critical.hit, 20);
    expect(result.passed, isFalse);
  });

  test('RG17 deduplicates merged DA lines and ignores inflated LF/LH', () {
    final result = evaluateCoverage(
      root,
      '${record('lib/core/domain/money.dart', 20, 19)}${record('lib/core/domain/money.dart', 20, 20)}${record('lib/app.dart', 80, 80)}LF:99999\nLH:99999\n',
    );
    expect(result.all.found, 100);
    expect(result.all.hit, 100);
  });

  test('RG17 supports absolute paths, file URIs, CRLF, checksum and zero-hit records', () {
    final result = evaluateCoverage(
      root,
      '${record('${root.path}/lib/core/domain/money.dart', 1, 1)}SF:${File('${root.path}/lib/app.dart').uri}\r\nDA:1,0,checksum\r\nend_of_record\r\n',
    );
    expect(result.all.found, 2);
    expect(result.all.hit, 1);
    expect(result.missingSources, isEmpty);
  });

  test('RG17 empty report or empty source record fails closed', () {
    expect(evaluateCoverage(root, '').passed, isFalse);
    final result = evaluateCoverage(root, 'SF:lib/app.dart\nend_of_record\n');
    expect(result.missingSources, hasLength(2));
    expect(result.all.percentage, 'n/a');
    expect(result.passed, isFalse);
  });

  test('RG17 malformed LCOV and lines outside source are rejected', () {
    for (final lcov in [
      'DA:1,1\n',
      'end_of_record\n',
      'SF:lib/app.dart\n',
      'SF:lib/app.dart\nSF:lib/main.dart\n',
      for (final da in ['0,1', '1,-1', 'a,1', '1,a', '1', '201,1'])
        'SF:lib/app.dart\nDA:$da\nend_of_record\n',
    ]) {
      expect(
        () => evaluateCoverage(root, lcov),
        throwsFormatException,
        reason: lcov,
      );
    }
  });

  test('RG17 no production sources cannot pass a percentage gate', () {
    Directory('${root.path}/lib').deleteSync(recursive: true);
    Directory('${root.path}/lib').createSync();
    expect(() => evaluateCoverage(root, ''), throwsFormatException);
  });
}
