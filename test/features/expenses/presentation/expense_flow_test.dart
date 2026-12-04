import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/features/categories/application/category_providers.dart';
import 'package:monthly_payment/features/categories/presentation/category_management_page.dart';
import 'package:monthly_payment/features/expenses/presentation/expense_form_page.dart';

import '../../../support/controlled_category_repository.dart';
import '../../../support/controlled_expense_repository.dart';
import '../../../support/database_fixture.dart';
import '../../../support/expense_ui_driver.dart';
import '../../../support/persistence_fixture.dart';

void main() {
  late AppDatabase db;
  late DatabaseFixture f;
  late ControlledExpenseRepository expenses;
  late ControlledCategoryRepository categories;
  setUp(() {
    db = memoryDatabase();
    f = DatabaseFixture(db);
    expenses = ControlledExpenseRepository(f.expenses);
    categories = ControlledCategoryRepository(f.categories);
  });
  tearDown(() => db.close());
  Future<ExpenseUiDriver> open(
    WidgetTester tester, {
    double scale = 1,
    List<CategoryRecord>? cachedCategories,
  }) async {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          expenseRepositoryProvider.overrideWithValue(expenses),
          categoryRepositoryProvider.overrideWithValue(categories),
          if (cachedCategories != null)
            categoriesProvider.overrideWith(
              (ref) => Stream.value(cachedCategories),
            ),
        ],
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: const MonthlyPaymentApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ExpenseUiDriver(tester);
  }

  Future<void> cancelBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('WS-RG08 repeated Add expense opens one form', (tester) async {
    final ui = await open(tester);
    await tester.scrollUntilVisible(
      find.text('Add expense'),
      180,
      scrollable: ui.worksheetScroll,
    );
    final action = tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Add expense'))
        .onPressed!;
    action();
    action();
    await tester.pumpAndSettle();
    expect(find.byType(ExpenseFormPage), findsOneWidget);
    await cancelBack(tester);
    expect(find.byType(ExpenseFormPage), findsNothing);
  });

  testWidgets(
    'WS-AC14 explicit Regular zero and 0.10 plus 0.20 display exactly once at every level',
    (tester) async {
      await f.seedCategories();
      final ui = await open(tester);
      for (final (name, amount) in [
        ('Zero', '0'),
        ('A', '0.10'),
        ('B', '0.20'),
      ]) {
        await ui.add();
        await ui.fields(
          name: name,
          amount: amount,
          root: 'อาหาร',
          child: 'อาหารทั่วไป',
        );
        await ui.save();
      }
      await ui.total('expenses', '0.30');
      await ui.total('balance', '−0.30');
      await ui.groupTotal(f.root, '0.30');
      await ui.expand(f.root, child: f.child);
      await ui.groupTotal(f.child, '0.30', child: true);
      expect((await f.expenses.getAll()).map((e) => e.amount.satang), [
        0,
        10,
        20,
      ]);
    },
  );

  testWidgets(
    'WS-AC20 pending category load blocks save without losing the draft',
    (tester) async {
      await f.seedCategories();
      final ui = await open(tester);
      final gate = Completer<void>();
      categories.watchGate = gate;
      await tester.scrollUntilVisible(
        find.text('Add expense'),
        180,
        scrollable: ui.worksheetScroll,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add expense'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ExpenseFormPage), findsOneWidget);
      await ui.enter('expense-name', 'Pending categories');
      await ui.enter('expense-amount', '10');
      await tester.ensureVisible(find.text('Save'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Wait for categories to load.'), findsOneWidget);
      expect(expenses.saves, 0);
      gate.complete();
      await tester.pumpAndSettle();
      await ui.choose('category-root', 'อาหาร');
      await ui.save();
      expect((await f.expenses.getAll()).single.name, 'Pending categories');
    },
  );

  testWidgets(
    'WS-AC03 / WS-AC09 / WS-AC12 regular CRUD moves between direct/main/child groups exactly once',
    (tester) async {
      await f.seedCategories();
      final ui = await open(tester);
      await ui.add();
      expect(find.byKey(const ValueKey('expense-months')), findsNothing);
      await ui.fields(
        name: 'Lunch อาหาร 🍜',
        amount: '1500.25',
        root: 'อาหาร',
        notes: 'หมายเหตุ 🍜',
      );
      await ui.save();
      final item = (await f.expenses.getAll()).single;
      expect(item.subcategoryId, isNull);
      expect(item.monthsRemaining, isNull);
      expect(item.notes, 'หมายเหตุ 🍜');
      await ui.total('expenses', '1,500.25');
      await ui.total('balance', '−1,500.25');
      await ui.groupTotal(f.root, '1,500.25');
      await ui.action(item.id!, f.root, 'Edit');
      await ui.enter('expense-amount', '1600');
      await ui.choose('category-child', 'อาหารทั่วไป');
      await ui.choose('category-root', 'ที่อยู่อาศัย');
      expect(
        tester
            .widget<DropdownButtonFormField<int>>(
              find.byKey(const ValueKey('category-child')),
            )
            .initialValue,
        isNull,
      );
      await ui.save();
      expect((await f.expenses.getAll()).single.id, item.id);
      expect((await f.expenses.getAll()).single.categoryId, f.otherRoot);
      expect((await f.expenses.getAll()).single.subcategoryId, isNull);
      await ui.groupTotal(f.root, '0.00');
      await ui.groupTotal(f.otherRoot, '1,600.00');
      await ui.total('expenses', '1,600.00');
      await ui.action(item.id!, f.otherRoot, 'Delete');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await f.expenses.getAll(), hasLength(1));
      await ui.action(item.id!, f.otherRoot, 'Delete');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete expense'));
      await tester.pumpAndSettle();
      await ui.total('expenses', '0.00');
      expect(await f.expenses.getAll(), isEmpty);
    },
  );

  testWidgets(
    'WS-AC04-07 installment 6 to 5 to Completed to 3 keeps identity and all contribution levels correct',
    (tester) async {
      await f.seedCategories();
      final ui = await open(tester);
      await ui.add();
      await ui.fields(
        name: 'Phone',
        amount: '2000',
        root: 'อาหาร',
        child: 'อาหารทั่วไป',
        months: '6',
      );
      await ui.save();
      final id = (await f.expenses.getAll()).single.id!;
      for (final (months, remaining, contribution) in [
        ('6', '12,000.00', '2,000.00'),
        ('5', '10,000.00', '2,000.00'),
        ('0', '0.00', '0.00'),
        ('3', '6,000.00', '2,000.00'),
      ]) {
        if (months != '6') {
          await ui.action(id, f.root, 'Edit', child: f.child);
          await ui.enter('expense-months', months);
          await ui.save();
        }
        await ui.total('expenses', contribution);
        await ui.groupTotal(f.root, contribution);
        await ui.expand(f.root, child: f.child);
        await ui.groupTotal(f.child, contribution, child: true);
        final card = find.byKey(ValueKey('expense-$id'));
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
        expect((await f.expenses.getAll()).single.id, id);
      }
    },
  );

  testWidgets(
    'WS-AC11 Regular and Installment switches require a fresh count and clear incompatible state',
    (tester) async {
      await f.seedCategories();
      final id = await f.expenses.save(f.expense());
      final ui = await open(tester);
      await ui.action(id, f.root, 'Edit');
      await ui.choose('expense-type', 'Installment');
      await ui.submit();
      expect(find.text('Enter months remaining.'), findsOneWidget);
      expect(expenses.saves, 0);
      await ui.enter('expense-months', '0');
      await ui.save();
      expect((await f.expenses.getById(id))!.isCompleted, isTrue);
      await ui.action(id, f.root, 'Edit');
      await ui.choose('expense-type', 'Regular');
      expect(find.byKey(const ValueKey('expense-months')), findsNothing);
      await ui.save();
      expect((await f.expenses.getById(id))!.monthsRemaining, isNull);
      await ui.total('expenses', '1,500.25');
      await ui.action(id, f.root, 'Edit');
      await ui.choose('expense-type', 'Installment');
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('expense-months')))
            .controller!
            .text,
        '',
      );
      await ui.enter('expense-months', '3');
      await ui.save();
      expect((await f.expenses.getById(id))!.monthsRemaining, 3);
    },
  );

  testWidgets(
    'WS-AC08 / WS-AC09 acceptance fixture entered through expense forms plus direct Food 500',
    (tester) async {
      await f.seedCategories();
      final installmentRoot = await f.categories.create('Installments');
      await f.income.save(
        IncomeItem(name: 'Salary', amount: Money.parse('30000')),
      );
      await f.income.save(
        IncomeItem(name: 'Extra', amount: Money.parse('2000')),
      );
      final ui = await open(tester);
      for (final (name, amount, root, child, months)
          in <(String, String, String, String?, String?)>[
            ('Rent', '8000', 'ที่อยู่อาศัย', null, null),
            ('General food', '4000', 'อาหาร', 'อาหารทั่วไป', null),
            ('Large meals', '2000', 'อาหาร', 'อาหารทั่วไป', null),
            ('Phone', '2000', 'Installments', null, '6'),
            ('Finished item', '1000', 'Installments', null, '0'),
          ]) {
        await ui.add();
        await ui.fields(
          name: name,
          amount: amount,
          root: root,
          child: child,
          months: months,
        );
        await ui.save();
      }
      await ui.total('income', '32,000.00');
      await ui.total('expenses', '16,000.00');
      await ui.total('balance', '16,000.00');
      await ui.groupTotal(f.root, '6,000.00');
      await ui.expand(f.root, child: f.child);
      await ui.groupTotal(f.child, '6,000.00', child: true);
      await ui.expand(installmentRoot);
      expect(find.text('Completed'), findsOneWidget);
      await ui.add();
      await ui.fields(name: 'Direct food', amount: '500', root: 'อาหาร');
      await ui.save();
      await ui.total('expenses', '16,500.00');
      await ui.total('balance', '15,500.00');
      await ui.groupTotal(f.root, '6,500.00');
      await ui.expand(f.root, child: f.child);
      await ui.groupTotal(f.child, '6,000.00', child: true);
      expect(await f.expenses.getAll(), hasLength(6));
    },
  );

  testWidgets(
    'WS-AC15 / WS-AC16 / WS-AC17 inline errors reject missing/malformed money/count/category; explicit zero saves',
    (tester) async {
      await f.seedCategories();
      final ui = await open(tester);
      await ui.add();
      await ui.submit();
      expect(find.text('Enter an expense name.'), findsOneWidget);
      expect(find.text('Enter an amount.'), findsOneWidget);
      expect(find.text('Choose a valid main category.'), findsOneWidget);
      await ui.enter('expense-name', 'Zero');
      await ui.choose('category-root', 'อาหาร');
      for (final bad in [
        '-1',
        '1.001',
        '1e3',
        '1,000',
        '92233720368547758.08',
      ]) {
        await ui.enter('expense-amount', bad);
        await ui.submit();
        expect(await f.expenses.getAll(), isEmpty);
      }
      await ui.enter('expense-amount', '0');
      await ui.choose('expense-type', 'Installment');
      for (final bad in ['', '-1', '1.5', 'abc', '9223372036854775808']) {
        await ui.enter('expense-months', bad);
        await ui.submit();
        expect(await f.expenses.getAll(), isEmpty);
      }
      expect(expenses.saves, 0);
      await ui.enter('expense-months', '0');
      await ui.save();
      expect((await f.expenses.getAll()).single.isCompleted, isTrue);
      await ui.total('expenses', '0.00');
    },
  );

  testWidgets(
    'WS-AC15 / WS-RG06 product and aggregate overflow retain input and atomically preserve saved rows',
    (tester) async {
      await f.seedCategories();
      final ui = await open(tester);
      await ui.add();
      await ui.fields(
        name: 'Boundary',
        amount: '92233720368547758.07',
        root: 'อาหาร',
        months: '2',
      );
      await ui.submit();
      expect(
        find.textContaining('The remaining amount exceeds'),
        findsOneWidget,
      );
      expect(expenses.saves, 0);
      expect(await f.expenses.getAll(), isEmpty);
      await ui.enter('expense-months', '1');
      await ui.save();
      final before = await snapshot(db);
      await ui.add();
      await ui.fields(name: 'Extra', amount: '0.01', root: 'อาหาร');
      await ui.submit();
      expect(find.textContaining('The total exceeds'), findsOneWidget);
      expect(await snapshot(db), before);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('expense-amount')))
            .controller!
            .text,
        '0.01',
      );
      await ui.enter('expense-amount', '0');
      await ui.save();
      expect(await f.expenses.getAll(), hasLength(2));
    },
  );

  testWidgets(
    'WS-AC17 / WS-RG17 stale cached child/main are revalidated at commit and reported beside the category fields',
    (tester) async {
      await f.seedCategories();
      final cached = await f.categories.getAll();
      final ui = await open(tester, cachedCategories: cached);
      await ui.add();
      await ui.fields(
        name: 'Stale',
        amount: '10',
        root: 'อาหาร',
        child: 'อาหารทั่วไป',
      );
      await f.categories.delete(f.child);
      await ui.submit();
      expect(find.text('Choose a matching subcategory.'), findsOneWidget);
      expect(await f.expenses.getAll(), isEmpty);
      await ui.choose('category-child', 'No subcategory');
      await f.categories.delete(f.root);
      await ui.submit();
      expect(find.text('Choose a valid main category.'), findsOneWidget);
      expect(await f.expenses.getAll(), isEmpty);
      await ui.choose('category-root', 'ที่อยู่อาศัย');
      await ui.save();
      expect((await f.expenses.getAll()).single.categoryId, f.otherRoot);
    },
  );

  testWidgets(
    'WS-AC05 / WS-AC12 / WS-RG06 Completed amount edits stay excluded; overflowing reactivation rolls back and individual delete preserves other items',
    (tester) async {
      await f.seedCategories();
      final id = await f.expenses.save(
        f.expense(
          type: ExpenseType.installment,
          monthsRemaining: 0,
          subcategoryId: f.child,
        ),
      );
      final regular = await f.expenses.save(
        f.expense(amount: Money.parse('10')),
      );
      final ui = await open(tester);
      await ui.action(id, f.root, 'Edit', child: f.child);
      await ui.enter('expense-amount', '92233720368547758.07');
      await ui.save();
      await ui.total('expenses', '10.00');
      await ui.expand(f.root, child: f.child);
      await ui.groupTotal(f.child, '0.00', child: true);
      await ui.action(id, f.root, 'Edit', child: f.child);
      await ui.enter('expense-months', '1');
      await ui.submit();
      expect(find.textContaining('The total exceeds'), findsOneWidget);
      expect((await f.expenses.getById(id))!.monthsRemaining, 0);
      await ui.enter('expense-months', '0');
      await ui.save();
      await ui.action(id, f.root, 'Delete', child: f.child);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete expense'));
      await tester.pumpAndSettle();
      await ui.total('expenses', '10.00');
      expect(await f.expenses.getById(id), isNull);
      expect((await f.expenses.getAll()).single.id, regular);
      await f.categories.delete(f.child);
      expect(
        (await f.categories.getAll()).any((c) => c.id == f.child),
        isFalse,
      );
    },
  );

  testWidgets(
    'WS-AC20 failed save retains every field without leaking SQL or claiming success and can retry',
    (tester) async {
      await f.seedCategories();
      final ui = await open(tester);
      expenses.failWrites = true;
      await ui.add();
      await ui.fields(
        name: 'Phone โทรศัพท์',
        amount: '2000.10',
        root: 'อาหาร',
        child: 'อาหารทั่วไป',
        months: '6',
        notes: 'เก็บข้อมูล 🍜',
      );
      await ui.submit();
      expect(
        find.text(
          'Could not save the expense. Your entries are kept. Try again.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Private SQL'), findsNothing);
      expect(find.text('Expense saved.'), findsNothing);
      expect(await f.expenses.getAll(), isEmpty);
      for (final (key, value) in [
        ('expense-name', 'Phone โทรศัพท์'),
        ('expense-amount', '2000.10'),
        ('expense-months', '6'),
        ('expense-notes', 'เก็บข้อมูล 🍜'),
      ]) {
        expect(
          tester
              .widget<TextFormField>(find.byKey(ValueKey(key)))
              .controller!
              .text,
          value,
        );
      }
      expenses.failWrites = false;
      await ui.save();
      final item = (await f.expenses.getAll()).single;
      expect(item.subcategoryId, f.child);
      expect(item.monthsRemaining, 6);
      expect(item.notes, 'เก็บข้อมูล 🍜');
    },
  );

  testWidgets(
    'WS-RG08 pending expense save disables fields/category/type and blocks duplicates and back',
    (tester) async {
      await f.seedCategories();
      final ui = await open(tester);
      await ui.add();
      await ui.fields(
        name: 'Pending',
        amount: '20',
        root: 'อาหาร',
        months: '2',
      );
      final gate = Completer<void>();
      expenses.writeGate = gate;
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Saving'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('expense-name')))
            .enabled,
        isFalse,
      );
      expect(
        tester
            .widget<DropdownButtonFormField<ExpenseType>>(
              find.byKey(const ValueKey('expense-type')),
            )
            .onChanged,
        isNull,
      );
      expect(
        tester
            .widget<DropdownButtonFormField<int>>(
              find.byKey(const ValueKey('category-root')),
            )
            .onChanged,
        isNull,
      );
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const ValueKey('expense-months')),
              matching: find.byType(TextField),
            ),
          )
          .onSubmitted!('2');
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(ExpenseFormPage), findsOneWidget);
      expect(expenses.saves, 1);
      gate.complete();
      await tester.pumpAndSettle();
      expect(await f.expenses.getAll(), hasLength(1));
      expect(find.byType(ExpenseFormPage), findsNothing);
    },
  );

  testWidgets(
    'WS-AC20 pending/failed delete disables duplicate actions, keeps saved totals and retries safely',
    (tester) async {
      await f.seedCategories();
      final id = await f.expenses.save(f.expense());
      final ui = await open(tester);
      await ui.action(id, f.root, 'Delete');
      final gate = Completer<void>();
      expenses.writeGate = gate;
      expenses.failWrites = true;
      await tester.tap(find.widgetWithText(FilledButton, 'Delete expense'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Add expense'),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Add income'),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<PopupMenuButton<String>>(
              find.byKey(ValueKey('expense-menu-$id')),
            )
            .enabled,
        isFalse,
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(expenses.deletes, 1);
      gate.complete();
      await tester.pumpAndSettle();
      expect(
        find.text('Could not delete the expense. Try again.'),
        findsOneWidget,
      );
      expect(await f.expenses.getAll(), hasLength(1));
      await ui.total('expenses', '1,500.25');
      expenses.failWrites = false;
      expenses.writeGate = null;
      await ui.action(id, f.root, 'Delete');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete expense'));
      await tester.pumpAndSettle();
      await ui.total('expenses', '0.00');
    },
  );

  testWidgets(
    'WS-RG09 clean/dirty category/type/notes/count navigation supports keep editing and discard',
    (tester) async {
      await f.seedCategories();
      final ui = await open(tester);
      await ui.add();
      await cancelBack(tester);
      expect(find.byType(ExpenseFormPage), findsNothing);
      for (final change in <Future<void> Function()>[
        () => ui.choose('expense-type', 'Installment'),
        () => ui.choose('category-root', 'อาหาร'),
        () => ui.enter('expense-notes', 'Notes'),
      ]) {
        await ui.add();
        await change();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        await cancelBack(tester);
        await tester.tap(find.widgetWithText(FilledButton, 'Discard changes'));
        await tester.pumpAndSettle();
      }
      final id = await f.expenses.save(
        f.expense(type: ExpenseType.installment, monthsRemaining: 6),
      );
      await tester.pumpAndSettle();
      await ui.action(id, f.root, 'Edit');
      await ui.enter('expense-months', '5');
      await cancelBack(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Discard changes'));
      await tester.pumpAndSettle();
      expect((await f.expenses.getById(id))!.monthsRemaining, 6);
      expect(expenses.saves, 0);
    },
  );

  testWidgets(
    'WS-AC17 / WS-AC20 / WS-RG16 no-category guidance opens category management without losing the expense draft',
    (tester) async {
      final ui = await open(tester);
      await ui.add();
      await ui.enter('expense-name', 'Keep draft');
      await ui.enter('expense-amount', '0.30');
      expect(
        find.text('Add a main category in Categories before selecting one.'),
        findsOneWidget,
      );
      final manage = find.widgetWithText(TextButton, 'Manage categories');
      await tester.ensureVisible(manage);
      final action = tester.widget<TextButton>(manage).onPressed!;
      action();
      action();
      await tester.pumpAndSettle();
      expect(find.byType(CategoryManagementPage), findsOneWidget);
      await tester.tap(find.text('Add main category'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('category-name')),
        'New category',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await cancelBack(tester);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('expense-name')))
            .controller!
            .text,
        'Keep draft',
      );
      await ui.choose('category-root', 'New category');
      await ui.save();
      await ui.total('expenses', '0.30');
    },
  );

  testWidgets(
    'WS-AC20 stale expense edit and delete report missing identities without recreating rows',
    (tester) async {
      await f.seedCategories();
      final id = await f.expenses.save(f.expense());
      final ui = await open(tester);
      await ui.action(id, f.root, 'Edit');
      await f.expenses.delete(id);
      await ui.enter('expense-amount', '2');
      await ui.submit();
      expect(
        find.text('This expense no longer exists. Refresh the worksheet.'),
        findsOneWidget,
      );
      expect(await f.expenses.getAll(), isEmpty);
      await cancelBack(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Discard changes'));
      await tester.pumpAndSettle();
      final next = await f.expenses.save(f.expense());
      await tester.pumpAndSettle();
      await ui.action(next, f.root, 'Delete');
      await f.expenses.delete(next);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete expense'));
      await tester.pumpAndSettle();
      expect(
        find.text('This expense no longer exists. Refresh the worksheet.'),
        findsOneWidget,
      );
      expect(await f.expenses.getAll(), isEmpty);
    },
  );

  testWidgets(
    'WS-AC20 expense read failure hides false zeros and retry restores saved source totals',
    (tester) async {
      await f.seedCategories();
      await f.expenses.save(f.expense());
      expenses.failReads = true;
      final ui = await open(tester);
      expect(find.byKey(const ValueKey('summary-expenses')), findsNothing);
      expect(
        find.text('Could not load worksheet. Your saved data is kept.'),
        findsOneWidget,
      );
      expenses.failReads = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      await ui.total('expenses', '1,500.25');
    },
  );

  testWidgets(
    'WS-AC17 / WS-AC20 category loading/error cannot bypass validation and retry keeps the expense draft',
    (tester) async {
      await f.seedCategories();
      categories.failWatch = true;
      final ui = await open(tester);
      await ui.add();
      await ui.enter('expense-name', 'Keep');
      await ui.enter('expense-amount', '10');
      await ui.submit();
      expect(find.text('Could not load categories.'), findsOneWidget);
      expect(expenses.saves, 0);
      categories.failWatch = false;
      await tester.ensureVisible(find.text('Retry loading categories'));
      await tester.tap(find.text('Retry loading categories'));
      await tester.pumpAndSettle();
      await ui.choose('category-root', 'อาหาร');
      await ui.save();
      expect((await f.expenses.getAll()).single.name, 'Keep');
    },
  );

  testWidgets(
    'WS-AC23 / WS-RG16 / WS-RG18 320x640 at 2.5x preserves Unicode, Completed and usable deletion confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.localesTestValue = const [Locale('th', 'TH')];
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await f.seedCategories();
      final ui = await open(tester, scale: 2.5);
      await ui.add();
      const name = 'โทรศัพท์สำหรับสมาชิกทุกคนในครอบครัว 🍜';
      await ui.fields(
        name: name,
        amount: '2000',
        root: 'อาหาร',
        child: 'อาหารทั่วไป',
        months: '0',
        notes: 'หมายเหตุที่ยาวและยังคงอยู่',
      );
      await ui.save();
      final id = (await f.expenses.getAll()).single.id!;
      await ui.expand(f.root, child: f.child);
      await tester.scrollUntilVisible(
        find.text('Completed'),
        180,
        scrollable: ui.worksheetScroll,
      );
      expect(find.text('Completed'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await ui.action(id, f.root, 'Edit', child: f.child);
      await ui.enter('expense-notes', 'Changed');
      await ui.save();
      expect((await f.expenses.getById(id))!.notes, 'Changed');
      expect((await f.expenses.getById(id))!.name, name);
      expect(tester.takeException(), isNull);
      await ui.action(id, f.root, 'Delete', child: f.child);
      expect(tester.takeException(), isNull);
      await tester.drag(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Cancel'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await f.expenses.getById(id), isNotNull);
      expect(tester.takeException(), isNull);
      await ui.action(id, f.root, 'Delete', child: f.child);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete expense'));
      await tester.pumpAndSettle();
      expect(await f.expenses.getById(id), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
