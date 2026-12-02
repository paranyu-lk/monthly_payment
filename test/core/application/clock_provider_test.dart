import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/application/clock_provider.dart';
import 'package:monthly_payment/core/domain/clock.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/year_month.dart';

import '../../support/fixed_clock.dart';

void main() {
  test('RG18 containers isolate injected calendar dates', () {
    final first = ProviderContainer.test(
      overrides: [
        clockProvider.overrideWithValue(FixedClock(LocalDate(2027, 1, 31))),
      ],
    );
    final second = ProviderContainer.test(
      overrides: [
        clockProvider.overrideWithValue(FixedClock(LocalDate(2028, 2, 29))),
      ],
    );
    expect(first.read(currentMonthProvider), YearMonth(2027, 1));
    expect(second.read(currentMonthProvider), YearMonth(2028, 2));
    expect(first.read(currentMonthProvider), YearMonth(2027, 1));
  });

  test('default provider wires the system clock without relying on today', () {
    final container = ProviderContainer.test();
    expect(container.read(clockProvider), isA<SystemClock>());
  });
}
