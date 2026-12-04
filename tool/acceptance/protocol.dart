import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

const acceptanceEnabled = bool.fromEnvironment('WORKSHEET_ACCEPTANCE');
const commandName = 'worksheet_acceptance_command.json';
const resultName = 'worksheet_acceptance_result.json';

final class AcceptanceFiles {
  AcceptanceFiles._(this.support, this.command, this.directory);
  final Directory support;
  final Map<String, dynamic> command;
  final Directory directory;
  String get phase => command['phase'] as String;
  File file(String name) => File('${directory.path}/$name');

  static Future<AcceptanceFiles> read() async {
    if (!acceptanceEnabled) {
      throw StateError('Explicit acceptance build required.');
    }
    final support = await getApplicationSupportDirectory();
    final command = jsonDecode(
      await File('${support.path}/$commandName').readAsString(),
    ) as Map<String, dynamic>;
    final run = command['run'] as String;
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(run)) {
      throw FormatException('Invalid acceptance run.');
    }
    final directory = Directory(
      '${support.path}/worksheet_acceptance_runs/$run',
    );
    await directory.create(recursive: true);
    return AcceptanceFiles._(support, command, directory);
  }

  Future<void> report(
    String status, {
    Map<String, Object?> details = const {},
  }) async {
    final now = DateTime.now();
    final result = <String, Object?>{
      'run': command['run'],
      'nonce': command['nonce'],
      'phase': phase,
      'status': status,
      'pid': pid,
      'utc': now.toUtc().toIso8601String(),
      'local': now.toIso8601String(),
      'timezone': now.timeZoneName,
      'offsetMinutes': now.timeZoneOffset.inMinutes,
      ...details,
    };
    final pending = File('${support.path}/$resultName.pending');
    await pending.writeAsString(jsonEncode(result), flush: true);
    await pending.rename('${support.path}/$resultName');
  }
}

/// No application HTTP request can succeed in this explicit test executable.
/// Android additionally removes INTERNET from the acceptance APK manifest.
final class DenyHttp extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw const SocketException('Network disabled for worksheet acceptance.');
}
