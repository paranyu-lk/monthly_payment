import 'package:flutter_test/flutter_test.dart';

import '../../tool/verification_steps.dart';

void main() {
  List<VerificationStep> steps(List<String> arguments) =>
      verificationSteps(arguments, dart: 'dart', flutter: 'flutter');

  test('RG17 quality runs format, analysis, schema consistency, tests and coverage in order', () {
    final plan = steps([]);
    expect(plan.map((step) => step.executable), [
      'dart',
      'flutter',
      'dart',
      'flutter',
      'dart',
    ]);
    expect(plan[0].arguments, [
      'format',
      '--output=none',
      '--set-exit-if-changed',
      'lib',
      'test',
      'tool',
      'integration_test',
    ]);
    expect(plan[1].arguments, ['analyze', '--no-pub']);
    expect(plan[2].arguments, ['run', 'tool/check_schema.dart']);
    expect(plan[3].arguments, [
      'test',
      '--no-pub',
      '--coverage',
      '--coverage-path=coverage/lcov.info',
      '--reporter=expanded',
    ]);
    expect(plan[4].arguments, ['run', 'tool/coverage_gate.dart']);
  });

  test(
    'mobile jobs build Android or unsigned iOS then run all integration tests',
    () {
      final android = steps(['mobile', 'android', 'emulator-5554']);
      expect(android[0].arguments, ['build', 'apk', '--debug', '--no-pub']);
      expect(android[1].arguments, [
        'test',
        '--no-pub',
        'integration_test',
        '-d',
        'emulator-5554',
      ]);
      final ios = steps(['mobile', 'ios', 'SIMULATOR_UDID']);
      expect(ios[0].arguments, [
        'build',
        'ios',
        '--simulator',
        '--debug',
        '--no-codesign',
        '--no-pub',
      ]);
      expect(ios[1].arguments.last, 'SIMULATOR_UDID');
    },
  );

  test('invalid mobile requests fail rather than silently skipping checks', () {
    for (final arguments in [
      <String>['unknown'],
      ['mobile'],
      ['mobile', 'web', 'id'],
      ['mobile', 'ios', ''],
      ['mobile', 'android', '  '],
      ['mobile', 'android', 'id', 'extra'],
    ]) {
      expect(() => steps(arguments), throwsFormatException);
    }
  });

  test('WS-AC24 acceptance routing invokes the restart/upgrade harness on either mobile platform', () {
    for (final platform in ['android', 'ios']) {
      final plan = steps(['acceptance', platform, 'device']);
      expect(plan, hasLength(1));
      expect(plan.single.executable, 'dart');
      expect(plan.single.arguments, [
        'run',
        'tool/mobile_acceptance.dart',
        platform,
        'device',
      ]);
    }
    expect(() => steps(['acceptance', 'web', 'device']), throwsFormatException);
    expect(() => steps(['acceptance', 'android', '']), throwsFormatException);
  });
}
