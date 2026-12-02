final class VerificationStep {
  const VerificationStep(this.executable, this.arguments);

  final String executable;
  final List<String> arguments;
}

/// Both local runs and CI use these same commands. Mobile jobs follow quality.
List<VerificationStep> verificationSteps(
  List<String> arguments, {
  required String dart,
  required String flutter,
}) {
  if (arguments.isEmpty) {
    return [
      VerificationStep(dart, [
        'format',
        '--output=none',
        '--set-exit-if-changed',
        'lib',
        'test',
        'tool',
        'integration_test',
      ]),
      VerificationStep(flutter, ['analyze', '--no-pub']),
      VerificationStep(dart, ['run', 'tool/check_schema.dart']),
      VerificationStep(flutter, [
        'test',
        '--no-pub',
        '--coverage',
        '--coverage-path=coverage/lcov.info',
        '--reporter=expanded',
      ]),
      VerificationStep(dart, ['run', 'tool/coverage_gate.dart']),
    ];
  }
  if (arguments.length != 3 ||
      arguments[0] != 'mobile' ||
      !['android', 'ios'].contains(arguments[1]) ||
      arguments[2].trim().isEmpty) {
    throw const FormatException(
      'Usage: dart run tool/verify.dart [mobile android|ios DEVICE_ID]',
    );
  }
  return [
    VerificationStep(
      flutter,
      arguments[1] == 'android'
          ? ['build', 'apk', '--debug', '--no-pub']
          : [
              'build',
              'ios',
              '--simulator',
              '--debug',
              '--no-codesign',
              '--no-pub',
            ],
    ),
    VerificationStep(flutter, [
      'test',
      '--no-pub',
      'integration_test',
      '-d',
      arguments[2],
    ]),
  ];
}
