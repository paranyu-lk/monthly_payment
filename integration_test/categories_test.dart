import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/application/clock_provider.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:monthly_payment/features/categories/presentation/category_form_page.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/database_fixture.dart';
import '../test/support/fixed_clock.dart';
import '../test/support/persistence_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'FR03 / AC26 category UI persists and protects paid financial records',
    (tester) async {
      final directory = await (await getTemporaryDirectory()).createTemp(
        'monthly_payment_categories_',
      );
      addTearDown(() async {
        if (await directory.exists()) await directory.delete(recursive: true);
      });
      AppDatabase open() => AppDatabase.open(directory: () async => directory);
      final db = open();
      final f = DatabaseFixture(db);
      late String before;
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              clockProvider.overrideWithValue(
                FixedClock(LocalDate(2027, 1, 15)),
              ),
            ],
            child: const MonthlyPaymentApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Manage categories'));
        await tester.pumpAndSettle();
        expect(
          find.text('No categories yet. Add a main category to get started.'),
          findsOneWidget,
        );
        Future<void> save(String value) async {
          await tester.enterText(
            find.byKey(const ValueKey('category-name')),
            value,
          );
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
        }

        Future<void> action(int id, String label) async {
          await tester.ensureVisible(find.byKey(ValueKey('category-menu-$id')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(ValueKey('category-menu-$id')));
          await tester.pumpAndSettle();
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }

        await tester.tap(find.text('Add main category'));
        await tester.pumpAndSettle();
        await save('อาหาร');
        final root = (await f.categories.getAll()).single;
        await action(root.id, 'Add subcategory');
        await save('อาหารทั่วไป');
        final child = (await f.categories.getAll()).last;
        expect(child.parentId, root.id);
        // Seed a paid record through the already-tested storage API; bill/payment
        // forms are delivered later. All category mutations below use real UI.
        final expense = await f.expenses.save(
          ExpenseRecord(
            month: YearMonth(2027, 1),
            name: 'ค่าอาหาร',
            kind: ExpenseKind.variable,
            planned: Money.parse('1500'),
            actual: Money.parse('1720'),
            categoryId: root.id,
            subcategoryId: child.id,
            paidOn: LocalDate(2027, 2, 1),
            isOverride: true,
          ),
        );
        await action(root.id, 'Rename');
        await save('อาหารประจำเดือน');
        await action(child.id, 'Rename');
        await save('มื้อหลัก');
        for (final id in [root.id, child.id]) {
          await action(id, 'Delete category');
          await tester.tap(
            find.widgetWithText(FilledButton, 'Delete category'),
          );
          await tester.pumpAndSettle();
          expect(
            find.textContaining('Remove those references before deleting it.'),
            findsWidgets,
          );
        }
        final paid = (await f.expenses.getById(expense))!;
        expect(paid.actual, Money.parse('1720'));
        expect(paid.isPaid, isTrue);
        expect(paid.paidOn, LocalDate(2027, 2, 1));
        expect(paid.categoryId, root.id);
        expect(paid.subcategoryId, child.id);
        await tester.tap(find.text('Add main category'));
        await tester.pumpAndSettle();
        await save('ไม่ใช้แล้ว');
        final unused = (await f.categories.getAll()).last.id;
        await action(unused, 'Delete category');
        await tester.tap(find.widgetWithText(FilledButton, 'Delete category'));
        await tester.pumpAndSettle();
        expect((await f.categories.getAll()), hasLength(2));
        expect(find.byType(CategoryFormPage), findsNothing);
        before = await snapshot(db);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await db.close();
      }
      final reopened = open();
      try {
        expect(await snapshot(reopened), before);
        expect(
          (await DatabaseFixture(
            reopened,
          ).categories.getAll()).map((row) => row.name),
          ['อาหารประจำเดือน', 'มื้อหลัก'],
        );
        expect(
          await reopened.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
      } finally {
        await reopened.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
