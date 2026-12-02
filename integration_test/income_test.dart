import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/database_fixture.dart';
import '../test/support/persistence_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'WS-AC02 / WS-AC14 / WS-AC18 native income CRUD updates totals and survives database reopen',
    (tester) async {
      final directory = await (await getTemporaryDirectory()).createTemp(
        'worksheet_income_',
      );
      addTearDown(() async {
        if (await directory.exists()) await directory.delete(recursive: true);
      });
      AppDatabase open() => AppDatabase.open(directory: () async => directory);
      final db = open();
      late String before;
      Future<void> total(String amount) async {
        final card = find.byKey(const ValueKey('summary-income'));
        await tester.scrollUntilVisible(card, -100);
        final value = find.descendant(
          of: card,
          matching: find.text('THB $amount'),
        );
        // Settled animations do not imply that a worker-isolate SQLite commit
        // and its snapshot notification have both reached the UI on a device.
        for (var frame = 0; frame < 600 && value.evaluate().isEmpty; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(value, findsOneWidget);
      }

      Future<void> add(String name, String amount, {String notes = ''}) async {
        await tester.scrollUntilVisible(find.text('Add income'), 150);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add income'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const ValueKey('income-name')), name);
        await tester.enterText(
          find.byKey(const ValueKey('income-amount')),
          amount,
        );
        if (notes.isNotEmpty) {
          await tester.enterText(
            find.byKey(const ValueKey('income-notes')),
            notes,
          );
        }
        await tester.scrollUntilVisible(
          find.text('Save'),
          120,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('income-form-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
      }

      Future<void> action(int id, String text) async {
        final menu = find.byKey(ValueKey('income-menu-$id'));
        await tester.ensureVisible(menu);
        await tester.pumpAndSettle();
        await tester.tap(menu);
        await tester.pumpAndSettle();
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [databaseProvider.overrideWithValue(db)],
            child: const MonthlyPaymentApp(),
          ),
        );
        await tester.pumpAndSettle();
        await add('Salary เงินเดือน', '30000', notes: 'เก็บหมายเหตุ 🍜');
        await add('Extra income', '2000');
        await total('32,000.00');
        final f = DatabaseFixture(db);
        final salary = (await f.income.getAll()).first;
        await action(salary.id!, 'Edit');
        await tester.enterText(
          find.byKey(const ValueKey('income-amount')),
          '31000',
        );
        await tester.scrollUntilVisible(
          find.text('Save'),
          120,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('income-form-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        await total('33,000.00');
        final extra = (await f.income.getAll()).last;
        await action(extra.id!, 'Delete');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(await f.income.getAll(), hasLength(2));
        await action(extra.id!, 'Delete');
        await tester.tap(find.widgetWithText(FilledButton, 'Delete income'));
        await tester.pumpAndSettle();
        await total('31,000.00');
        expect(await f.income.getById(extra.id!), isNull);
        await add('Zero', '0');
        await add('Satang A', '0.10');
        await add('Satang B', '0.20');
        await total('31,000.30');
        before = await snapshot(db);
        expect((await f.income.getAll()).first.notes, 'เก็บหมายเหตุ 🍜');
        await tester.pumpWidget(const SizedBox());
      } finally {
        await db.close();
      }
      final reopened = open();
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [databaseProvider.overrideWithValue(reopened)],
            child: const MonthlyPaymentApp(),
          ),
        );
        await tester.pumpAndSettle();
        await total('31,000.30');
        expect(await snapshot(reopened), before);
        expect(
          (await worksheetService(DatabaseFixture(reopened)).summary()).balance,
          Money.parse('31000.30'),
        );
        expect(find.text('Paid'), findsNothing);
        expect(find.byType(DatePickerDialog), findsNothing);
        await tester.pumpWidget(const SizedBox());
      } finally {
        await reopened.close();
      }
    },
  );
}
