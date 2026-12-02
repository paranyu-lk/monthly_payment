import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/application/clock_provider.dart';
import 'package:monthly_payment/core/domain/local_date.dart';

import '../test/support/first_launch_assertions.dart';
import '../test/support/fixed_clock.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'AC01 first-launch shell on device with deterministic local date',
    (tester) async {
      runApp(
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
}
