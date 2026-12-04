const acceptancePhases = [
  'legacy',
  'interrupt',
  'prepare',
  'verify',
  'pending',
  'final',
];

bool isVerifiedEmulator(
  String serial,
  String qemu,
  String hardware,
  String product,
) {
  final emulatorSerial = serial.startsWith('emulator-');
  if (emulatorSerial && qemu == '1') return true;
  if (emulatorSerial ||
      qemu == '1' ||
      ['ranchu', 'goldfish', 'cutf_cvm'].contains(hardware) ||
      product.contains('sdk_gphone') ||
      product.contains('cuttlefish')) {
    throw StateError(
      'Ambiguous virtual device cannot count as physical or receive clock changes.',
    );
  }
  return false;
}

/// Reject stale reports, reused processes, and incomplete crash checkpoints.
final class AcceptanceEvidence {
  AcceptanceEvidence(this.run);
  final String run;
  final List<Map<String, dynamic>> reports = [];
  void record(
    Map<String, dynamic> value,
    String phase,
    String nonce, {
    int? year,
    int? offset,
  }) {
    if (value['run'] != run ||
        value['phase'] != phase ||
        value['nonce'] != nonce) {
      throw StateError('Stale acceptance report.');
    }
    if (reports.length >= acceptancePhases.length ||
        acceptancePhases[reports.length] != phase) {
      throw StateError('Invalid acceptance phase order.');
    }
    final expectedStatus = phase == 'interrupt' || phase == 'pending'
        ? 'paused'
        : 'complete';
    if (value['status'] != expectedStatus) {
      throw StateError('Acceptance failed: ${value['error'] ?? value}');
    }
    final process = value['pid'];
    if (process is! int ||
        process <= 0 ||
        reports.any((r) => r['pid'] == process)) {
      throw StateError('A fresh OS process was not proven.');
    }
    if (phase == 'interrupt' &&
        (value['uncommittedCategories'] != 1 || value['markerRows'] != 0)) {
      throw StateError('Import was not interrupted inside its transaction.');
    }
    if (phase == 'pending' &&
        (value['pendingSave'] != true || value['uncommittedIncomeRows'] != 6)) {
      throw StateError('Pending UI/save checkpoint missing.');
    }
    if (year != null && DateTime.parse(value['utc'] as String).year != year) {
      throw StateError('Native clock change was not observed.');
    }
    if (offset != null && value['offsetMinutes'] != offset) {
      throw StateError('Native timezone change was not observed.');
    }
    reports.add(Map.unmodifiable(value));
  }

  void finish() {
    if (reports.length != acceptancePhases.length) {
      throw StateError('Acceptance phases incomplete.');
    }
    final finalReport = reports.last;
    if (finalReport['incomeCount'] != 5 ||
        finalReport['expenseCount'] != 8 ||
        finalReport['phoneMonths'] != 5) {
      throw StateError('Expected saved item/count evidence missing.');
    }
    if (finalReport['snapshot'] != reports[3]['snapshot']) {
      throw StateError('Pending write or clock change altered committed data.');
    }
  }
}
