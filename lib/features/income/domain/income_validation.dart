import '../../../core/domain/financial_records.dart';
import '../../../core/domain/money.dart';

String? incomeNameError(String? value) =>
    value == null || value.trim().isEmpty ? 'Enter an income name.' : null;
String? incomeAmountError(String? value) {
  if (value == null || value.trim().isEmpty) return 'Enter an amount.';
  try {
    Money.parse(value);
    return null;
  } on FormatException catch (error) {
    return error.message;
  }
}

String incomeFailureMessage(Object error, String fallback) =>
    error is MissingRecord
    ? 'This income no longer exists. Refresh the worksheet.'
    : fallback;
