import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/application/clock_provider.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/main.dart' as entrypoint;

import '../../../support/first_launch_assertions.dart';
import '../../../support/fixed_clock.dart';

void main() {
  testWidgets(
    'AC01 first launch: Thai current month, five zero totals, no sample finances',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(FixedClock(LocalDate(2027, 1, 15))),
          ],
          child: const MonthlyPaymentApp(),
        ),
      );
      await tester.pumpAndSettle();
      await expectEmptyJanuary2027(tester);
    },
  );

  testWidgets(
    'RG15 first launch scrolls without overflow at 2.5x text on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(FixedClock(LocalDate(2027, 1, 15))),
          ],
          child: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2.5)),
            child: MonthlyPaymentApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        MediaQuery.textScalerOf(tester.element(find.byType(Scaffold)))
            .scale(10),
        25,
      );
      await expectEmptyJanuary2027(tester);
    },
  );

  testWidgets('bootstrap installs the production ProviderScope and app', (
    tester,
  ) async {
    entrypoint.main();
    await tester.pumpAndSettle();
    expect(find.byType(ProviderScope), findsOneWidget);
    expect(find.byType(MonthlyPaymentApp), findsOneWidget);
    expect(find.text('แผนรายเดือน'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
