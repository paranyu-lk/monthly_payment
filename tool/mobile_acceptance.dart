import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'acceptance/evidence.dart';

const androidPackage = 'com.example.monthly_payment.acceptance';
const iosPackage = 'com.example.monthlyPayment';

Future<ProcessResult> command(
  String executable,
  List<String> args, {
  Map<String, String>? environment,
  bool allowFailure = false,
}) async {
  final result = await Process.run(
    executable,
    args,
    environment: environment,
  ).timeout(const Duration(minutes: 20));
  if (result.exitCode != 0 && !allowFailure) {
    throw ProcessException(
      executable,
      args,
      '${result.stdout}\n${result.stderr}',
      result.exitCode,
    );
  }
  return result;
}

final class AcceptanceDevice {
  AcceptanceDevice(this.platform, this.id, this.artifacts);
  final String platform;
  final String id;
  final Directory artifacts;
  late String support;
  late bool emulator;
  final Map<String, String> deviceDetails = {};
  String get package => platform == 'android' ? androidPackage : iosPackage;
  String get sdk =>
      Platform.environment['ANDROID_SDK_ROOT'] ??
      Platform.environment['ANDROID_HOME'] ??
      p.join(Platform.environment['HOME']!, 'Library', 'Android', 'sdk');
  String get adb => p.join(sdk, 'platform-tools', 'adb');
  Future<ProcessResult> a(List<String> args, {bool allowFailure = false}) =>
      command(adb, ['-s', id, ...args], allowFailure: allowFailure);
  Future<ProcessResult> s(
    List<String> args, {
    Map<String, String>? environment,
    bool allowFailure = false,
  }) => command(
    'xcrun',
    ['simctl', ...args],
    environment: environment,
    allowFailure: allowFailure,
  );
  Future<void> validate() async {
    if (platform == 'android') {
      await a(['get-state']);
      for (final property in [
        'ro.kernel.qemu',
        'ro.hardware',
        'ro.product.name',
        'ro.product.model',
        'ro.build.version.sdk',
        'ro.build.version.release',
      ]) {
        deviceDetails[property] = (await a(['shell', 'getprop', property]))
            .stdout
            .toString()
            .trim();
      }
      emulator = isVerifiedEmulator(
        id,
        deviceDetails['ro.kernel.qemu']!,
        deviceDetails['ro.hardware']!,
        deviceDetails['ro.product.name']!,
      );
      support = 'files';
    } else {
      final inventory = jsonDecode(
        (await s(['list', 'devices', '--json'])).stdout as String,
      ) as Map<String, dynamic>;
      final devices = (inventory['devices'] as Map).values
          .expand((v) => v as List)
          .cast<Map>();
      final device = devices.singleWhere((d) => d['udid'] == id);
      if (device['state'] != 'Booted' ||
          !(device['name'] as String).startsWith('Worksheet Acceptance')) {
        throw StateError(
          'Use a booted, isolated Worksheet Acceptance simulator.',
        );
      }
      emulator = true;
    }
  }

  Future<void> install(String artifact) async {
    if (platform == 'android') {
      final buildTools =
          Directory(p.join(sdk, 'build-tools'))
              .listSync()
              .whereType<Directory>()
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      final aapt = p.join(buildTools.last.path, 'aapt');
      final permissions =
          (await command(aapt, ['dump', 'permissions', artifact])).stdout
              as String;
      final badging =
          (await command(aapt, ['dump', 'badging', artifact])).stdout as String;
      if (!badging.contains("package: name='$androidPackage'") ||
          permissions.contains('android.permission.INTERNET')) {
        throw StateError(
          'Acceptance APK must be isolated and have no INTERNET permission.',
        );
      }
      await File(
        p.join(artifacts.path, '${p.basename(artifact)}.permissions.txt'),
      ).writeAsString(permissions);
      await a(['install', '-r', '-d', artifact]);
      await a(['shell', 'run-as', package, 'mkdir', '-p', 'files']);
    } else {
      await s(['install', id, artifact]);
      final container = (await s(['get_app_container', id, package, 'data']))
          .stdout
          .toString()
          .trim();
      final next = p.join(container, 'Library', 'Application Support');
      support = next;
      await Directory(support).create(recursive: true);
      final witness = File(p.join(support, 'worksheet_acceptance_witness.txt'));
      final token = p.basename(artifacts.path);
      if (_installedBefore) {
        if (!await witness.exists() || await witness.readAsString() != token) {
          throw StateError('Upgrade did not preserve app data.');
        }
      } else {
        await witness.writeAsString(token, flush: true);
      }
      _installedBefore = true;
      await File(p.join('build', 'acceptance', 'clock_shim.dylib'))
          .copy(p.join(support, 'clock_shim.dylib'));
    }
  }

  bool _installedBefore = false;
  Future<void> writeCommand(Map<String, Object?> value) async {
    final file = File(p.join(artifacts.path, 'command.json'));
    await file.writeAsString(jsonEncode(value), flush: true);
    if (platform == 'android') {
      final remote = '/data/local/tmp/worksheet-acceptance-$id.json';
      await a(['push', file.path, remote]);
      await a([
        'shell',
        'run-as',
        package,
        'cp',
        remote,
        'files/worksheet_acceptance_command.json',
      ]);
    } else {
      await file.copy(p.join(support, 'worksheet_acceptance_command.json'));
    }
  }

  Future<Map<String, dynamic>?> result() async {
    try {
      final text = platform == 'android'
          ? (await a([
              'exec-out',
              'run-as',
              package,
              'cat',
              'files/worksheet_acceptance_result.json',
            ], allowFailure: true)).stdout.toString()
          : await File(p.join(support, 'worksheet_acceptance_result.json'))
                .readAsString();
      return jsonDecode(text) as Map<String, dynamic>;
    } on Object {
      return null;
    }
  }

  Future<void> launch(int epoch, String timezone) async {
    if (platform == 'android') {
      await a([
        'shell',
        'am',
        'start',
        '-W',
        '-n',
        '$package/com.example.monthly_payment.MainActivity',
      ]);
    } else {
      await s(
        ['launch', id, package],
        environment: {
          'SIMCTL_CHILD_DYLD_INSERT_LIBRARIES': p.join(
            support,
            'clock_shim.dylib',
          ),
          'SIMCTL_CHILD_WORKSHEET_ACCEPTANCE_EPOCH': '$epoch',
          'SIMCTL_CHILD_TZ': timezone,
        },
      );
    }
  }

  Future<void> stop({int? expectedPid}) async {
    if (platform == 'android') {
      if (expectedPid != null &&
          (await a(['shell', 'pidof', package])).stdout.toString().trim() !=
              '$expectedPid') {
        throw StateError('Checkpoint process is no longer live.');
      }
      await a(['shell', 'am', 'force-stop', package]);
      if ((await a([
        'shell',
        'pidof',
        package,
      ], allowFailure: true)).stdout.toString().trim().isNotEmpty) {
        throw StateError('Process did not terminate.');
      }
    } else {
      if (expectedPid != null) {
        final alive = await s(['spawn', id, 'launchctl', 'list']);
        if (!(alive.stdout as String)
            .split('\n')
            .any(
              (line) =>
                  line.trimLeft().startsWith('$expectedPid\t') &&
                  line.contains(package),
            )) {
          throw StateError('Checkpoint process is no longer live.');
        }
      }
      final stopped = await s([
        'terminate',
        id,
        package,
      ], allowFailure: expectedPid == null);
      if (expectedPid != null && stopped.exitCode != 0) {
        throw StateError('Process did not terminate.');
      }
    }
  }

  final Map<String, String> _settings = {};
  String? _timezone;
  Future<void> clock(int epoch, String timezone) async {
    if (platform != 'android' || !emulator) return;
    if (_settings.isEmpty) {
      for (final key in ['auto_time', 'auto_time_zone']) {
        _settings[key] = (await a(['shell', 'settings', 'get', 'global', key]))
            .stdout
            .toString()
            .trim();
        await a(['shell', 'settings', 'put', 'global', key, '0']);
      }
      _timezone = (await a(['shell', 'getprop', 'persist.sys.timezone'])).stdout
          .toString()
          .trim();
    }
    await a(['shell', 'cmd', 'alarm', 'set-timezone', timezone]);
    await a(['shell', 'cmd', 'alarm', 'set-time', '${epoch * 1000}']);
  }

  Future<void> restoreClock() async {
    if (_settings.isEmpty) return;
    await a([
      'shell',
      'cmd',
      'alarm',
      'set-time',
      '${DateTime.now().millisecondsSinceEpoch}',
    ]);
    if (_timezone?.isNotEmpty == true) {
      await a(['shell', 'cmd', 'alarm', 'set-timezone', _timezone!]);
    }
    for (final entry in _settings.entries) {
      await a([
        'shell',
        'settings',
        entry.value == 'null' ? 'delete' : 'put',
        'global',
        entry.key,
        if (entry.value != 'null') entry.value,
      ]);
    }
  }
}

Future<void> main(List<String> args) async {
  try {
    if (args.length != 2 ||
        !['android', 'ios'].contains(args[0]) ||
        !RegExp(r'^[a-zA-Z0-9_.:-]+$').hasMatch(args[1])) {
      throw const FormatException(
        'Usage: dart run tool/mobile_acceptance.dart android|ios DEVICE_ID',
      );
    }
    final platform = args[0];
    final run = 'r4_${DateTime.now().microsecondsSinceEpoch}_$pid';
    final artifacts = await Directory(p.join('build', 'acceptance', run))
        .create(recursive: true);
    final device = AcceptanceDevice(platform, args[1], artifacts);
    await device.validate();
    final flutter =
        Platform.environment['FLUTTER_BIN'] ??
        p.normalize(
          p.join(
            p.dirname(Platform.resolvedExecutable),
            '..',
            '..',
            '..',
            'flutter',
          ),
        );
    if (platform == 'ios') {
      final architecture = (await command('uname', [
        '-m',
      ])).stdout.toString().trim();
      if (!['arm64', 'x86_64'].contains(architecture)) {
        throw StateError('Unsupported simulator architecture.');
      }
      await command('xcrun', [
        '--sdk',
        'iphonesimulator',
        'clang',
        '-arch',
        architecture,
        '-mios-simulator-version-min=13.0',
        '-dynamiclib',
        'tool/acceptance/clock_shim.c',
        '-o',
        'build/acceptance/clock_shim.dylib',
      ]);
    }
    final builds = <String, String>{};
    for (final (target, version) in [('legacy_app', 1), ('worksheet_app', 2)]) {
      stdout.writeln('Building $target version $version for $platform');
      final built = await command(flutter, [
        'build',
        platform == 'android' ? 'apk' : 'ios',
        if (platform == 'ios') ...['--simulator', '--no-codesign'],
        '--debug',
        '--no-pub',
        '--dart-define=WORKSHEET_ACCEPTANCE=true',
        '--build-number=$version',
        '-t',
        'tool/acceptance/$target.dart',
      ]);
      await File(p.join(artifacts.path, '$target.build.log'))
          .writeAsString('${built.stdout}\n${built.stderr}');
      if (platform == 'android') {
        builds[target] = (await File(
          'build/app/outputs/flutter-apk/app-debug.apk',
        ).copy(p.join(artifacts.path, '$target.apk'))).path;
      } else {
        final destination = p.join(artifacts.path, '$target.app');
        await command('cp', [
          '-R',
          'build/ios/iphonesimulator/Runner.app',
          destination,
        ]);
        builds[target] = destination;
      }
    }
    final evidence = AcceptanceEvidence(run);
    final report = <String, Object?>{
      'run': run,
      'platform': platform,
      'device': args[1],
      'physical': !device.emulator,
      'deviceDetails': device.deviceDetails,
      'installs': [],
      'reports': evidence.reports,
    };
    try {
      await device.install(builds['legacy_app']!);
      (report['installs'] as List).add({'version': 1});
      for (var i = 0; i < acceptancePhases.length; i++) {
        final phase = acceptancePhases[i];
        await device.stop();
        if (phase == 'interrupt') {
          await device.install(builds['worksheet_app']!);
          (report['installs'] as List).add({'version': 2});
        }
        final date = i < 3
            ? DateTime.utc(2027, 1, 31, 12)
            : i < 5
            ? DateTime.utc(2028, 2, 1, 12)
            : DateTime.utc(2029, 12, 31, 23);
        final timezone = i < 3
            ? 'Asia/Bangkok'
            : i < 5
            ? 'Pacific/Kiritimati'
            : 'Pacific/Honolulu';
        final offset = i < 3
            ? 420
            : i < 5
            ? 840
            : -600;
        final epoch = date.millisecondsSinceEpoch ~/ 1000;
        await device.clock(epoch, timezone);
        final nonce = '$run-$i';
        await device.writeCommand({
          'run': run,
          'phase': phase,
          'nonce': nonce,
          'scale': phase == 'final' ? 2.5 : 1,
        });
        stdout.writeln('Launching $phase in a fresh process');
        await device.launch(epoch, timezone);
        final watch = Stopwatch()..start();
        Map<String, dynamic>? value;
        while (watch.elapsed < const Duration(minutes: 10)) {
          final next = await device.result();
          if (next?['nonce'] == nonce) {
            value = next;
            break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 200));
        }
        if (value == null) throw StateError('Timed out waiting for $phase.');
        evidence.record(
          value,
          phase,
          nonce,
          year: device.emulator ? date.year : null,
          offset: device.emulator ? offset : null,
        );
        await File(p.join(artifacts.path, '$phase.json'))
            .writeAsString(jsonEncode(value), flush: true);
        await device.stop(expectedPid: value['pid'] as int);
        stdout.writeln(
          'Passed $phase: pid ${value['pid']}, native clock ${value['utc']}',
        );
      }
      evidence.finish();
      report['status'] = 'passed';
      await File(p.join(artifacts.path, 'report.json')).writeAsString(
        const JsonEncoder.withIndent('  ').convert(report),
        flush: true,
      );
      stdout.writeln(
        'Acceptance passed; evidence: ${artifacts.path}/report.json',
      );
    } finally {
      await device.restoreClock();
    }
  } on Object catch (error, stack) {
    stderr.writeln('Acceptance failed: $error\n$stack');
    exitCode = 1;
  }
}
