import '../../../core/domain/financial_records.dart';
import '../../../core/domain/money.dart';

String? expenseNameError(String? value) =>
    value == null || value.trim().isEmpty ? 'Enter an expense name.' : null;

String? expenseAmountError(String? value) {
  if (value == null || value.trim().isEmpty) return 'Enter an amount.';
  try {
    Money.parse(value);
    return null;
  } on FormatException catch (error) {
    return error.message;
  }
}

String? remainingMonthsError(String? value) {
  if (value == null || value.trim().isEmpty) return 'Enter months remaining.';
  try {
    parseRemainingMonths(value);
    return null;
  } on FormatException catch (error) {
    return error.message;
  }
}

String? installmentProductError(String amount, String months) {
  if (expenseAmountError(amount) != null ||
      remainingMonthsError(months) != null) {
    return null;
  }
  try {
    Money.parse(amount) * parseRemainingMonths(months);
    return null;
  } on RangeError {
    return 'The remaining amount exceeds the supported range. Reduce the amount or months remaining.';
  }
}

enum ExpenseCategoryField { main, child }

final class ExpenseCategoryFailure implements Exception {
  const ExpenseCategoryFailure(this.field);
  final ExpenseCategoryField field;
}

String expenseFailureMessage(Object error, String fallback) =>
    error is MissingRecord
    ? 'This expense no longer exists. Refresh the worksheet.'
    : fallback;
