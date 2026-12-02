import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/first_launch_assertions.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'WS-AC01 native first launch has three zero totals and no calendar identity',
    (tester) async {
      final directory = await (await getTemporaryDirectory()).createTemp(
        'worksheet_first_launch_',
      );
      final db = AppDatabase.open(directory: () async => directory);
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [databaseProvider.overrideWithValue(db)],
            child: const MonthlyPaymentApp(),
          ),
        );
        await tester.pumpAndSettle();
        await expectEmptyWorksheet(tester);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await db.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
