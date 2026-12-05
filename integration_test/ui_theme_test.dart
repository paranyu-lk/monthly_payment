import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/database_fixture.dart';
import '../test/support/expense_ui_driver.dart';
import '../test/support/persistence_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'UI-1 / WS-AC08 / WS-AC23 native Soft focus hierarchy, grouped source data and themed navigation',
    (tester) async {
      final directory = await (await getTemporaryDirectory()).createTemp(
        'ui1_',
      );
      final db = AppDatabase.open(directory: () async => directory);
      try {
        final f = DatabaseFixture(db);
        await populatePersistenceFixture(f);
        final before = await snapshot(db);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [databaseProvider.overrideWithValue(db)],
            child: const MonthlyPaymentApp(),
          ),
        );
        await tester.pumpAndSettle();
        final balance = find.byKey(const ValueKey('summary-balance'));
        final income = find.byKey(const ValueKey('summary-income'));
        final theme = Theme.of(tester.element(balance));
        expect(theme.scaffoldBackgroundColor, const Color(0xFFEFE8DD));
        expect(theme.colorScheme.secondary, const Color(0xFF76ABAE));
        expect(theme.colorScheme.primary, const Color(0xFFFF5722));
        expect(
          tester.getTopLeft(balance).dy,
          lessThan(tester.getTopLeft(income).dy),
        );
        final ui = ExpenseUiDriver(tester);
        await ui.total('income', '32,000.00');
        await ui.total('expenses', '16,000.00');
        await ui.total('balance', '16,000.00');
        await ui.expand(f.root, child: f.child);
        await ui.groupTotal(f.child, '6,000.00', child: true);
        await ui.expand(f.otherRoot);
        expect(find.text('Completed'), findsOneWidget);
        expect(find.text('THB 1,000.00 × 0 months = THB 0.00'), findsOneWidget);
        await ui.add();
        expect(find.byKey(const ValueKey('expense-name')), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Manage categories'));
        await tester.pumpAndSettle();
        expect(find.text('Categories'), findsOneWidget);
        expect(
          Theme.of(tester.element(find.text('Categories'))).colorScheme.primary,
          const Color(0xFFFF5722),
        );
        expect(await snapshot(db), before);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await db.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
