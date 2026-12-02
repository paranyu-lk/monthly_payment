import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/features/income/domain/income_validation.dart';

void main() {
  test('WS-AC15 / WS-AC17 income validation retains valid zero and rejects missing/malformed values', () {
    for (final name in [null, '', '  ']) {
      expect(incomeNameError(name), 'Enter an income name.');
    }
    expect(incomeNameError(' Salary เงินเดือน 🍜 '), isNull);
    for (final value in [null, '', ' ']) {
      expect(incomeAmountError(value), 'Enter an amount.');
    }
    for (final value in [
      '-1',
      '1.111',
      '1e3',
      '1,000',
      '92233720368547758.08',
    ]) {
      expect(incomeAmountError(value), isNotNull);
    }
    for (final value in ['0', '0.10', ' 30000.25 ']) {
      expect(incomeAmountError(value), isNull);
    }
    expect(
      incomeFailureMessage(MissingRecord(1), 'fallback'),
      contains('no longer exists'),
    );
    expect(
      incomeFailureMessage(StateError('private SQL'), 'fallback'),
      'fallback',
    );
  });
}
