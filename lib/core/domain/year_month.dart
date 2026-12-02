/// Gregorian calendar month, persisted as YYYY-MM without timezone conversion.
final class YearMonth implements Comparable<YearMonth> {
  YearMonth(this.year, this.month) {
    RangeError.checkValueInInterval(year, 1, 9999, 'year');
    RangeError.checkValueInInterval(month, 1, 12, 'month');
  }

  factory YearMonth.fromDateTime(DateTime value) =>
      YearMonth(value.year, value.month);

  factory YearMonth.parse(String text) {
    if (!RegExp(r'^\d{4}-\d{2}$').hasMatch(text)) {
      throw FormatException('Expected YYYY-MM', text);
    }
    try {
      return YearMonth(
        int.parse(text.substring(0, 4)),
        int.parse(text.substring(5)),
      );
    } on ArgumentError {
      throw FormatException('Invalid calendar month', text);
    }
  }

  final int year;
  final int month;

  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  int clampDay(int scheduledDay) {
    RangeError.checkValueInInterval(scheduledDay, 1, 31, 'scheduledDay');
    return scheduledDay > daysInMonth ? daysInMonth : scheduledDay;
  }

  YearMonth addMonths(int count) {
    final index = (year - 1) * 12 + month - 1;
    // Check before addition so even extreme native int input cannot wrap.
    RangeError.checkValueInInterval(
      count,
      -index,
      9999 * 12 - 1 - index,
      'count',
    );
    final result = index + count;
    return YearMonth(result ~/ 12 + 1, result % 12 + 1);
  }

  @override
  int compareTo(YearMonth other) {
    final byYear = year.compareTo(other.year);
    return byYear == 0 ? month.compareTo(other.month) : byYear;
  }

  @override
  bool operator ==(Object other) =>
      other is YearMonth && year == other.year && month == other.month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
}
