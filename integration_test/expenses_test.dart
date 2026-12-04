import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/database_fixture.dart';
import '../test/support/expense_ui_driver.dart';
import '../test/support/persistence_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'WS-AC03-12 / WS-AC18 native expense fixture, manual installments, category guards and durable reopen',
    (tester) async {
      final directory = await (await getTemporaryDirectory()).createTemp(
        'worksheet_expenses_',
      );
      addTearDown(() async {
        if (await directory.exists()) await directory.delete(recursive: true);
      });
      AppDatabase open() => AppDatabase.open(directory: () async => directory);
      Future<void> mount(AppDatabase db) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [databaseProvider.overrideWithValue(db)],
            child: const MonthlyPaymentApp(),
          ),
        );
        await tester.pumpAndSettle();
      }

      final db = open();
      final ui = ExpenseUiDriver(tester);
      late String before;
      late int food;
      late int general;
      late int housing;
      late int installments;
      late int finishedCategory;
      late int phoneId;
      try {
        final f = DatabaseFixture(db);
        food = await f.categories.create('Food');
        general = await f.categories.create('General', parentId: food);
        housing = await f.categories.create('Housing');
        installments = await f.categories.create('Installments');
        finishedCategory = await f.categories.create(
          'Finished',
          parentId: installments,
        );
        await mount(db);
        Future<void> income(String name, String amount) async {
          await tester.scrollUntilVisible(
            find.text('Add income'),
            180,
            scrollable: ui.worksheetScroll,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Add income'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey('income-name')),
            name,
          );
          await tester.enterText(
            find.byKey(const ValueKey('income-amount')),
            amount,
          );
          await tester.scrollUntilVisible(
            find.text('Save'),
            180,
            scrollable: find
                .descendant(
                  of: find.byKey(const ValueKey('income-form-scroll')),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          await ui.waitFor(find.byKey(const ValueKey('worksheet-scroll')));
        }

        await income('Salary', '30000');
        await income('Extra income', '2000');
        for (final (name, amount, root, child, months)
            in <(String, String, String, String?, String?)>[
              ('Rent', '8000', 'Housing', null, null),
              ('General food', '4000', 'Food', 'General', null),
              ('Large meals', '2000', 'Food', 'General', null),
              ('Phone โทรศัพท์', '2000', 'Installments', null, '6'),
              ('Finished item', '1000', 'Installments', 'Finished', '0'),
            ]) {
          await ui.add();
          await ui.fields(
            name: name,
            amount: amount,
            root: root,
            child: child,
            months: months,
            notes: 'เก็บหมายเหตุ 🍜',
          );
          await ui.save();
        }
        await ui.total('income', '32,000.00');
        await ui.total('expenses', '16,000.00');
        await ui.total('balance', '16,000.00');
        await ui.groupTotal(food, '6,000.00');
        await ui.expand(food, child: general);
        await ui.groupTotal(general, '6,000.00', child: true);
        phoneId = (await f.expenses.getAll())
            .singleWhere((e) => e.name == 'Phone โทรศัพท์')
            .id!;
        for (final (months, remaining, expenses, balance) in [
          ('5', '10,000.00', '16,000.00', '16,000.00'),
          ('0', '0.00', '14,000.00', '18,000.00'),
          ('3', '6,000.00', '16,000.00', '16,000.00'),
        ]) {
          await ui.action(phoneId, installments, 'Edit');
          await ui.enter('expense-months', months);
          await ui.save();
          await ui.total('expenses', expenses);
          await ui.total('balance', balance);
          await ui.expand(installments);
          final card = find.byKey(ValueKey('expense-$phoneId'));
          expect(
            find.descendant(
              of: card,
              matching: find.text(
                'THB 2,000.00 × $months months = THB $remaining',
              ),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(of: card, matching: find.text('Completed')),
            months == '0' ? findsOneWidget : findsNothing,
          );
        }
        await ui.action(phoneId, installments, 'Edit');
        await ui.choose('expense-type', 'Regular');
        await ui.save();
        expect((await f.expenses.getById(phoneId))!.monthsRemaining, isNull);
        await ui.action(phoneId, installments, 'Edit');
        await ui.choose('expense-type', 'Installment');
        await ui.enter('expense-months', '3');
        await ui.save();
        await ui.add();
        await ui.fields(name: 'Direct food', amount: '500', root: 'Food');
        await ui.save();
        final direct = (await f.expenses.getAll()).last;
        await ui.total('expenses', '16,500.00');
        await ui.groupTotal(food, '6,500.00');
        await ui.action(direct.id!, food, 'Edit');
        await ui.enter('expense-amount', '600');
        await ui.choose('category-root', 'Housing');
        await ui.save();
        await ui.groupTotal(food, '6,000.00');
        await ui.groupTotal(housing, '8,600.00');
        await ui.total('expenses', '16,600.00');
        await ui.action(direct.id!, housing, 'Delete');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(await f.expenses.getById(direct.id!), isNotNull);
        await ui.action(direct.id!, housing, 'Delete');
        await tester.tap(find.widgetWithText(FilledButton, 'Delete expense'));
        await tester.pumpAndSettle();
        await ui.total('expenses', '16,000.00');
        expect(await f.expenses.getById(direct.id!), isNull);
        await tester.tap(find.byTooltip('Manage categories'));
        await tester.pumpAndSettle();
        Future<void> categoryAction(int id, String action) async {
          final menu = find.byKey(ValueKey('category-menu-$id'));
          await tester.scrollUntilVisible(menu, 180);
          await tester.pumpAndSettle();
          await tester.tap(menu);
          await tester.pumpAndSettle();
          await tester.tap(find.text(action));
          await tester.pumpAndSettle();
        }

        await categoryAction(finishedCategory, 'Delete category');
        await tester.tap(find.widgetWithText(FilledButton, 'Delete category'));
        await tester.pumpAndSettle();
        await ui.waitFor(
          find.textContaining('Remove those references before deleting it.'),
        );
        final financialBefore = (await f.expenses.getAll())
            .map(
              (e) => (
                e.id,
                e.amount.satang,
                e.type,
                e.categoryId,
                e.subcategoryId,
                e.monthsRemaining,
                e.notes,
              ),
            )
            .toList();
        await categoryAction(food, 'Rename');
        await tester.enterText(
          find.byKey(const ValueKey('category-name')),
          'Meals อาหาร',
        );
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        await ui.waitFor(find.text('Categories'));
        expect(
          (await f.expenses.getAll())
              .map(
                (e) => (
                  e.id,
                  e.amount.satang,
                  e.type,
                  e.categoryId,
                  e.subcategoryId,
                  e.monthsRemaining,
                  e.notes,
                ),
              )
              .toList(),
          financialBefore,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await ui.groupTotal(food, '6,000.00');
        expect(find.text('Meals อาหาร'), findsOneWidget);
        for (final (name, amount) in [
          ('Zero', '0'),
          ('Satang A', '0.10'),
          ('Satang B', '0.20'),
        ]) {
          await ui.add();
          await ui.fields(name: name, amount: amount, root: 'Meals อาหาร');
          await ui.save();
        }
        await ui.total('expenses', '16,000.30');
        await ui.total('balance', '15,999.70');
        await ui.groupTotal(food, '6,000.30');
        before = await snapshot(db);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await db.close();
      }
      final reopened = open();
      try {
        expect(await snapshot(reopened), before);
        await mount(reopened);
        await ui.total('income', '32,000.00');
        await ui.total('expenses', '16,000.30');
        await ui.total('balance', '15,999.70');
        await ui.expand(installments, child: finishedCategory);
        expect(find.text('Completed'), findsOneWidget);
        final phone = (await DatabaseFixture(reopened).expenses
            .getById(phoneId))!;
        expect(phone.type, ExpenseType.installment);
        expect(phone.monthsRemaining, 3);
        expect(phone.notes, 'เก็บหมายเหตุ 🍜');
        expect(find.byType(DatePickerDialog), findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await reopened.close();
      }
    },
  );
}
