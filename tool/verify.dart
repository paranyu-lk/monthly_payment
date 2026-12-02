import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'verification_steps.dart';

Future<void> main(List<String> arguments) async {
  try {
    final dart = Platform.resolvedExecutable;
    final sibling = p.normalize(
      p.join(
        p.dirname(dart),
        '..',
        '..',
        '..',
        Platform.isWindows ? 'flutter.bat' : 'flutter',
      ),
    );
    final flutter =
        Platform.environment['FLUTTER_BIN'] ??
        (File(sibling).existsSync() ? sibling : 'flutter');
    final steps = verificationSteps(arguments, dart: dart, flutter: flutter);
    final pinned = (jsonDecode(
      File('.fvmrc').readAsStringSync(),
    ) as Map<String, dynamic>)['flutter'];
    final version = await Process.run(flutter, [
      '--version',
      '--machine',
    ], runInShell: Platform.isWindows);
    if (version.exitCode != 0) {
      throw StateError('Flutter version check failed: ${version.stderr}');
    }
    final actual = (jsonDecode(
      version.stdout as String,
    ) as Map<String, dynamic>)['frameworkVersion'];
    if (actual != pinned) {
      throw StateError('Flutter $pinned required; found $actual');
    }
    stdout.writeln(
      'Flutter $actual; Dart ${Platform.version.split(' ').first}',
    );
    if (arguments.isEmpty) {
      final stale = File('coverage/lcov.info');
      if (stale.existsSync()) stale.deleteSync();
    }
    for (final step in steps) {
      stdout.writeln('> ${step.executable} ${step.arguments.join(' ')}');
      final process = await Process.start(
        step.executable,
        step.arguments,
        mode: ProcessStartMode.inheritStdio,
        runInShell: Platform.isWindows,
      );
      final result = await process.exitCode;
      if (result != 0) {
        exitCode = result;
        return;
      }
    }
  } on Object catch (error) {
    stderr.writeln('Verification failed: $error');
    exitCode = 1;
  }
}
