import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/domain/money.dart';

void main() {
  group('AC23 / RG09 exact money', () {
    test('0.10 + 0.20 is exactly 0.30 with two decimal places', () {
      final result = Money.parse('0.10') + Money.parse('0.20');
      expect(result.satang, 30);
      expect(result.format(), '0.30');
    });

    test('accepts explicit zero, whole values and one or two decimals', () {
      for (final entry in {
        '0': 0,
        '0.00': 0,
        '0.0': 0,
        '12': 1200,
        '12.3': 1230,
        '12.34': 1234,
        ' 001.20 ': 120,
      }.entries) {
        expect(Money.parse(entry.key).satang, entry.value);
      }
      expect(Money.zero, Money.parse('0'));
    });

    test('AC25 rejects missing, negative, malformed and overprecise input', () {
      for (final value in [
        '',
        ' ',
        '-1',
        '-0',
        '+1',
        '0.001',
        '1.234',
        '.5',
        '1.',
        '1,000',
        '1e3',
        'NaN',
        'Infinity',
        '๑',
        '1 2',
        '1\n2',
      ]) {
        expect(() => Money.parse(value), throwsFormatException, reason: value);
      }
    });

    test(
      'supports exact signed 64-bit boundaries and rejects parse overflow',
      () {
        expect(Money.parse('92233720368547758.07').satang, 9223372036854775807);
        for (final text in [
          '92233720368547758.08',
          '99999999999999999999999999999999999',
        ]) {
          expect(() => Money.parse(text), throwsFormatException);
        }
        const max = Money.fromSatang(9223372036854775807);
        const min = Money.fromSatang(-9223372036854775808);
        expect(max.format(), '92,233,720,368,547,758.07');
        expect(min.format(), '−92,233,720,368,547,758.08');
        expect(() => max + const Money.fromSatang(1), throwsRangeError);
        expect(() => min - const Money.fromSatang(1), throwsRangeError);
        expect(() => max - min, throwsRangeError);
        expect(max + min, const Money.fromSatang(-1));
      },
    );

    test('balances preserve negative values and format/group correctly', () {
      expect(
        (Money.parse('10000') - Money.parse('12000')).format(),
        '−2,000.00',
      );
      expect(Money.parse('1234567.89').toString(), '1,234,567.89');
      expect(const Money.fromSatang(-1).format(), '−0.01');
      expect(Money.zero.format(), '0.00');
    });

    test('value equality, hashing and ordering use satang', () {
      final value = Money.parse('1.00');
      expect(value, const Money.fromSatang(100));
      expect(value.hashCode, const Money.fromSatang(100).hashCode);
      expect(value == Money.zero, isFalse);
      expect(value == Object(), isFalse);
      expect(value.compareTo(Money.zero), greaterThan(0));
      expect(Money.zero.compareTo(value), lessThan(0));
      expect(value.compareTo(Money.parse('1')), 0);
    });

    test(
      'RG10 addition/subtraction invariants across deterministic amounts',
      () {
        for (var a = 0; a < 10000; a += 137) {
          final left = Money.fromSatang(a);
          final right = Money.fromSatang(a * 3 + 1);
          expect((left + right) - right, left);
          expect((left - right) + right, left);
        }
      },
    );
  });
}
