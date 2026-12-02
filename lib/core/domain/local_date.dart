import 'year_month.dart';

/// Calendar fields only. Storage never converts this value through UTC/local time.
final class LocalDate implements Comparable<LocalDate> {
  LocalDate(this.year, this.month, this.day) {
    final calendarMonth = YearMonth(year, month);
    RangeError.checkValueInInterval(day, 1, calendarMonth.daysInMonth, 'day');
  }

  factory LocalDate.fromDateTime(DateTime value) =>
      LocalDate(value.year, value.month, value.day);

  factory LocalDate.parse(String text) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
      throw FormatException('Expected YYYY-MM-DD', text);
    }
    try {
      return LocalDate(
        int.parse(text.substring(0, 4)),
        int.parse(text.substring(5, 7)),
        int.parse(text.substring(8)),
      );
    } on ArgumentError {
      throw FormatException('Invalid calendar date', text);
    }
  }

  final int year;
  final int month;
  final int day;

  YearMonth get yearMonth => YearMonth(year, month);

  @override
  int compareTo(LocalDate other) {
    final byMonth = yearMonth.compareTo(other.yearMonth);
    return byMonth == 0 ? day.compareTo(other.day) : byMonth;
  }

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      year == other.year &&
      month == other.month &&
      day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$yearMonth-${day.toString().padLeft(2, '0')}';
}
