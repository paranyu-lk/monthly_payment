import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/features/expenses/domain/expense_validation.dart';

void main() {
  test('WS-AC15 / WS-AC16 / WS-AC17 validates required money/counts and checked product including zero', () {
    for (final missing in [null, '', ' ']) {
      expect(expenseNameError(missing), 'Enter an expense name.');
      expect(expenseAmountError(missing), 'Enter an amount.');
      expect(remainingMonthsError(missing), 'Enter months remaining.');
    }
    expect(expenseNameError(' เงิน 🍜 '), isNull);
    for (final bad in [
      '-1',
      '.1',
      '1.001',
      '1e3',
      '1,000',
      '92233720368547758.08',
    ]) {
      expect(expenseAmountError(bad), isNotNull);
    }
    for (final bad in ['-1', '0.1', '1e3', 'abc', '9223372036854775808']) {
      expect(remainingMonthsError(bad), isNotNull);
    }
    expect(expenseAmountError(' 0.00 '), isNull);
    expect(remainingMonthsError(' 0 '), isNull);
    expect(remainingMonthsError('9223372036854775807'), isNull);
    expect(installmentProductError('', ''), isNull);
    expect(installmentProductError('1', ''), isNull);
    expect(installmentProductError('0', '9223372036854775807'), isNull);
    expect(installmentProductError('92233720368547758.07', '0'), isNull);
    expect(installmentProductError('92233720368547758.07', '1'), isNull);
    expect(
      installmentProductError('92233720368547758.07', '2'),
      contains('remaining amount exceeds'),
    );
    expect(
      expenseFailureMessage(MissingRecord(1), 'fallback'),
      contains('no longer exists'),
    );
    expect(
      expenseFailureMessage(StateError('Private SQL'), 'fallback'),
      'fallback',
    );
  });
}
