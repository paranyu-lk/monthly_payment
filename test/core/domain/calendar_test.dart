import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/domain/clock.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:monthly_payment/core/presentation/calendar_labels.dart';

void main() {
  group('YearMonth', () {
    test('RG08 round trips calendar fields without timezone conversion', () {
      for (final value in [
        YearMonth(1, 1),
        YearMonth(2027, 1),
        YearMonth(9999, 12),
      ]) {
        expect(YearMonth.parse(value.toString()), value);
        expect(YearMonth.parse(value.toString()).hashCode, value.hashCode);
      }
      expect(
        YearMonth.fromDateTime(DateTime.utc(2027, 1, 31, 23)),
        YearMonth(2027, 1),
      );
      expect(YearMonth.fromDateTime(DateTime(2027, 2, 1)), YearMonth(2027, 2));
    });

    test(
      'rejects invalid months and storage strings instead of normalizing',
      () {
        for (final pair in [(0, 1), (10000, 1), (2027, 0), (2027, 13)]) {
          expect(() => YearMonth(pair.$1, pair.$2), throwsRangeError);
        }
        for (final text in [
          '',
          '2027-1',
          '2027-01-01',
          '2027-00',
          '2027-13',
          '0000-01',
          '2027-01x',
        ]) {
          expect(() => YearMonth.parse(text), throwsFormatException);
        }
      },
    );

    test(
      'AC15 / AC16 clamps scheduled days, retaining original day externally',
      () {
        expect(
          [for (var m = 1; m <= 3; m++) YearMonth(2027, m).clampDay(31)],
          [31, 28, 31],
        );
        expect(YearMonth(2028, 2).clampDay(29), 29);
        expect(YearMonth(2027, 4).clampDay(31), 30);
        expect(YearMonth(2027, 1).clampDay(1), 1);
        expect(YearMonth(2000, 2).daysInMonth, 29);
        expect(YearMonth(1900, 2).daysInMonth, 28);
        expect(YearMonth(2100, 2).daysInMonth, 28);
        expect(() => YearMonth(2027, 1).clampDay(0), throwsRangeError);
        expect(() => YearMonth(2027, 1).clampDay(32), throwsRangeError);
      },
    );

    test(
      'crosses year boundaries in both directions with range protection',
      () {
        expect(YearMonth(2026, 12).addMonths(1), YearMonth(2027, 1));
        expect(YearMonth(2027, 1).addMonths(-1), YearMonth(2026, 12));
        expect(YearMonth(2027, 1).addMonths(0), YearMonth(2027, 1));
        expect(YearMonth(2027, 1).addMonths(12), YearMonth(2028, 1));
        expect(() => YearMonth(1, 1).addMonths(-1), throwsRangeError);
        expect(() => YearMonth(9999, 12).addMonths(1), throwsRangeError);
        expect(
          () => YearMonth(2027, 1).addMonths(9223372036854775807),
          throwsRangeError,
        );
      },
    );

    test('orders by year then month and provides value equality', () {
      final values = [
        YearMonth(2028, 1),
        YearMonth(2027, 12),
        YearMonth(2027, 1),
      ]..sort();
      expect(values, [
        YearMonth(2027, 1),
        YearMonth(2027, 12),
        YearMonth(2028, 1),
      ]);
      expect(YearMonth(2027, 1).compareTo(YearMonth(2027, 1)), 0);
      expect(YearMonth(2027, 1) == YearMonth(2028, 1), isFalse);
      expect(YearMonth(2027, 1) == Object(), isFalse);
    });

    test(
      'RG21 English month labels use all twelve months and Gregorian years',
      () {
        final expected = [
          'January',
          'February',
          'March',
          'April',
          'May',
          'June',
          'July',
          'August',
          'September',
          'October',
          'November',
          'December',
        ];
        for (var m = 1; m <= 12; m++) {
          expect(monthLabel(YearMonth(2027, m)), '${expected[m - 1]} 2027');
        }
      },
    );
  });

  group('LocalDate / Clock', () {
    test('RG08 serializes date fields unchanged for UTC and local values', () {
      for (final source in [
        DateTime.utc(2027, 1, 31, 23, 59),
        DateTime(2027, 1, 31, 23, 59),
      ]) {
        final value = LocalDate.fromDateTime(source);
        expect(value.toString(), '2027-01-31');
        expect(LocalDate.parse(value.toString()), value);
        expect(value.yearMonth, YearMonth(2027, 1));
        expect(value.hashCode, LocalDate(2027, 1, 31).hashCode);
      }
      expect(LocalDate(1, 1, 1).toString(), '0001-01-01');
    });

    test('rejects invalid calendar dates and malformed storage values', () {
      for (final parts in [
        (2027, 2, 29),
        (2027, 1, 0),
        (2027, 4, 31),
        (2027, 13, 1),
      ]) {
        expect(() => LocalDate(parts.$1, parts.$2, parts.$3), throwsRangeError);
      }
      for (final text in [
        '',
        '2027-1-01',
        '2027-01-1',
        '2027-01-01T00:00:00Z',
        '2027-02-29',
        '0000-01-01',
        '2027-13-01',
      ]) {
        expect(() => LocalDate.parse(text), throwsFormatException);
      }
      expect(LocalDate.parse('2028-02-29'), LocalDate(2028, 2, 29));
    });

    test('orders dates and compares values without timestamps', () {
      final values = [
        LocalDate(2028, 1, 1),
        LocalDate(2027, 12, 31),
        LocalDate(2027, 12, 1),
      ]..sort();
      expect(values, [
        LocalDate(2027, 12, 1),
        LocalDate(2027, 12, 31),
        LocalDate(2028, 1, 1),
      ]);
      expect(values[0].compareTo(LocalDate(2027, 12, 1)), 0);
      expect(values[0] == Object(), isFalse);
      expect(values[0] == LocalDate(2027, 12, 2), isFalse);
      expect(values[0] == LocalDate(2027, 11, 1), isFalse);
      expect(values[0] == LocalDate(2026, 12, 1), isFalse);
    });

    test(
      'RG18 clock uses injected instant and re-reads local calendar today',
      () {
        var now = DateTime(2027, 12, 31, 23, 59);
        final clock = SystemClock(now: () => now);
        expect(clock.today(), LocalDate(2027, 12, 31));
        now = DateTime(2028, 1, 1);
        expect(clock.today(), LocalDate(2028, 1, 1));
        final utcClock = SystemClock(now: () => DateTime.utc(2027, 1, 31, 23));
        expect(
          utcClock.today(),
          LocalDate.fromDateTime(DateTime.utc(2027, 1, 31, 23).toLocal()),
        );
      },
    );
  });
}
