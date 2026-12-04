import 'package:flutter_test/flutter_test.dart';

import '../../tool/acceptance/evidence.dart';

Map<String, dynamic> report(int index) => {
  'run': 'test',
  'phase': acceptancePhases[index],
  'nonce': 'n$index',
  'pid': 100 + index,
  'status': index == 1 || index == 4 ? 'paused' : 'complete',
  'utc': '2028-02-01T12:00:00Z',
  'offsetMinutes': 840,
  'uncommittedCategories': 1,
  'markerRows': 0,
  'pendingSave': true,
  'uncommittedIncomeRows': 6,
  'incomeCount': 5,
  'expenseCount': 8,
  'phoneMonths': 5,
  'snapshot': index < 3 ? 'before' : 'edited',
};

void main() {
  test('WS-AC24 physical proof and clock control reject ambiguous virtual-device identities', () {
    expect(
      isVerifiedEmulator('emulator-5556', '1', 'ranchu', 'sdk_gphone'),
      isTrue,
    );
    expect(isVerifiedEmulator('USB_PHONE', '', 'qcom', 'phone'), isFalse);
    for (final (serial, qemu, hardware, product) in [
      ('emulator-5556', '0', 'qcom', 'phone'),
      ('remote:5555', '1', 'ranchu', 'sdk_gphone'),
      ('USB', '0', 'goldfish', 'phone'),
      ('USB', '0', 'qcom', 'sdk_gphone64_arm64'),
    ]) {
      expect(
        () => isVerifiedEmulator(serial, qemu, hardware, product),
        throwsStateError,
      );
    }
  });
  test('WS-AC18-22 proof requires six distinct processes, paused transactions and unchanged committed snapshot', () {
    final proof = AcceptanceEvidence('test');
    for (var i = 0; i < 6; i++) {
      proof.record(
        report(i),
        acceptancePhases[i],
        'n$i',
        year: 2028,
        offset: 840,
      );
    }
    proof.finish();
    expect(proof.reports, hasLength(6));
    expect(() => proof.reports.first['pid'] = 999, throwsUnsupportedError);
  });
  test('WS-AC24 stale, reordered, failed and reused-process reports cannot establish acceptance', () {
    for (final patch in <Map<String, dynamic>>[
      {'run': 'other'},
      {'phase': 'final'},
      {'nonce': 'old'},
      {'pid': 0},
      {'status': 'failed', 'error': 'Fixture failure'},
    ]) {
      final proof = AcceptanceEvidence('test');
      expect(
        () => proof.record({...report(0), ...patch}, 'legacy', 'n0'),
        throwsStateError,
      );
      expect(proof.reports, isEmpty);
    }
    final proof = AcceptanceEvidence('test')..record(report(0), 'legacy', 'n0');
    expect(
      () => proof.record({...report(1), 'pid': 100}, 'interrupt', 'n1'),
      throwsStateError,
    );
    expect(() => proof.record(report(2), 'prepare', 'n2'), throwsStateError);
    expect(proof.finish, throwsStateError);
  });
  test('WS-AC19 native clock and timezone must actually change; metadata claims alone cannot pass', () {
    for (final patch in <Map<String, dynamic>>[
      {'utc': '2027-02-01T12:00:00Z'},
      {'offsetMinutes': 420},
    ]) {
      final proof = AcceptanceEvidence('test');
      expect(
        () => proof.record(
          {...report(0), ...patch},
          'legacy',
          'n0',
          year: 2028,
          offset: 840,
        ),
        throwsStateError,
      );
    }
  });
  test(
    'WS-AC22 crash checkpoints require a real partial import and pending save',
    () {
      for (final patch in <Map<String, dynamic>>[
        {'uncommittedCategories': 0},
        {'markerRows': 1},
      ]) {
        final proof = AcceptanceEvidence('test')
          ..record(report(0), 'legacy', 'n0');
        expect(
          () => proof.record({...report(1), ...patch}, 'interrupt', 'n1'),
          throwsStateError,
        );
      }
      final proof = AcceptanceEvidence('test');
      for (var i = 0; i < 4; i++) {
        proof.record(report(i), acceptancePhases[i], 'n$i');
      }
      expect(
        () =>
            proof.record({...report(4), 'pendingSave': false}, 'pending', 'n4'),
        throwsStateError,
      );
      expect(
        () => proof.record(
          {...report(4), 'uncommittedIncomeRows': 5},
          'pending',
          'n4',
        ),
        throwsStateError,
      );
    },
  );
  test('WS-AC18 atomic recovery proof rejects changed rows, lost fields/counts or incomplete phases', () {
    for (final patch in <Map<String, dynamic>>[
      {'snapshot': 'uncommitted data'},
      {'incomeCount': 6},
      {'expenseCount': 7},
      {'phoneMonths': 4},
    ]) {
      final proof = AcceptanceEvidence('test');
      for (var i = 0; i < 6; i++) {
        proof.record(
          {...report(i), if (i == 5) ...patch},
          acceptancePhases[i],
          'n$i',
        );
      }
      expect(proof.finish, throwsStateError);
    }
  });
}
