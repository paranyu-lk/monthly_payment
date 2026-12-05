import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/main.dart' as entrypoint;

import '../../../support/database_fixture.dart';
import '../../../support/expense_ui_driver.dart';
import '../../../support/first_launch_assertions.dart';
import '../../../support/persistence_fixture.dart';

void main() {
  late AppDatabase db;
  late DatabaseFixture f;
  setUp(() {
    db = memoryDatabase();
    f = DatabaseFixture(db);
  });
  tearDown(() => db.close());
  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: const MonthlyPaymentApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> total(WidgetTester tester, String key, String amount) async {
    final card = find.byKey(ValueKey('summary-$key'));
    await tester.scrollUntilVisible(card, -120);
    expect(
      find.descendant(of: card, matching: find.text('THB $amount')),
      findsOneWidget,
    );
  }

  testWidgets(
    'WS-AC01 / WS-AC23 empty English worksheet on Thai device has three zero totals without dates',
    (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('th', 'TH')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await open(tester);
      await expectEmptyWorksheet(tester);
      expect(find.byTooltip('Manage categories'), findsOneWidget);
      expect(
        MaterialLocalizations.of(tester.element(find.byType(Scaffold)))
            .cancelButtonLabel,
        'Cancel',
      );
      expect(find.textContaining('USD'), findsNothing);
    },
  );
  testWidgets(
    'WS-AC08 / WS-AC13 existing source items show real grouped expenses and negative balance',
    (tester) async {
      await populatePersistenceFixture(f);
      await open(tester);
      await total(tester, 'income', '32,000.00');
      await total(tester, 'expenses', '16,000.00');
      await total(tester, 'balance', '16,000.00');
      await tester.scrollUntilVisible(
        find.byKey(ValueKey('expense-category-${f.root}')),
        150,
      );
      expect(
        find.descendant(
          of: find.byKey(ValueKey('expense-category-${f.root}')),
          matching: find.text('THB 6,000.00'),
        ),
        findsOneWidget,
      );
      final salary = (await f.income.getAll()).first;
      await f.income.save(f.incomeRecord(id: salary.id, amount: Money.zero));
      await tester.pumpAndSettle();
      await total(tester, 'balance', '−14,000.00');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'WS-AC13 / WS-AC19 negative THB balance and stored count survive advancing the UI clock',
    (tester) async {
      await f.seedCategories();
      await f.income.save(f.incomeRecord(amount: Money.parse('10000')));
      await f.expenses.save(
        f.expense(
          amount: Money.parse('12000'),
          type: ExpenseType.installment,
          monthsRemaining: 6,
        ),
      );
      final before = await snapshot(db);
      await open(tester);
      await total(tester, 'income', '10,000.00');
      await total(tester, 'expenses', '12,000.00');
      await total(tester, 'balance', '−2,000.00');
      await tester.pump(const Duration(days: 400));
      await tester.pumpAndSettle();
      expect(await snapshot(db), before);
      await total(tester, 'balance', '−2,000.00');
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'WS-AC23 three totals and empty states remain usable at 2.5x on 320x640',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await open(tester, scale: 2.5);
      await expectEmptyWorksheet(tester);
    },
  );
  testWidgets(
    'WS-AC20 failed initialization exposes retry instead of false zero totals',
    (tester) async {
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
      var fail = true;
      await db.close();
      db = memoryDatabase(
        legacyCategories: () async {
          if (fail) throw StateError('Private SQL');
          return [];
        },
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const MonthlyPaymentApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Could not load worksheet. Your saved data is kept.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('summary-income')), findsNothing);
      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      await expectEmptyWorksheet(tester);
    },
  );
  testWidgets('bootstrap uses the production scope with an isolated database', (
    tester,
  ) async {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
    // Start a cold frame before runApp's warm-up frame; the fake test clock
    // restarts between tests while the scheduler can retain its prior timestamp.
    await tester.pumpWidget(const SizedBox());
    entrypoint.main(database: db);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(ProviderScope), findsOneWidget);
    expect(find.byType(MonthlyPaymentApp), findsOneWidget);
    expect(find.byKey(const ValueKey('summary-income')), findsOneWidget);
    expect(find.text('THB 0.00'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'UI-1 Balance leads the summary and Income/Expenses share a row when space allows',
    (tester) async {
      await populatePersistenceFixture(f);
      final before = await snapshot(db);
      await open(tester);
      final balance = find.byKey(const ValueKey('summary-balance'));
      final income = find.byKey(const ValueKey('summary-income'));
      final expenses = find.byKey(const ValueKey('summary-expenses'));
      expect(
        tester.getTopLeft(balance).dy,
        lessThan(tester.getTopLeft(income).dy),
      );
      expect(tester.getTopLeft(income).dy, tester.getTopLeft(expenses).dy);
      expect(
        tester.getTopLeft(income).dx,
        lessThan(tester.getTopLeft(expenses).dx),
      );
      await total(tester, 'balance', '16,000.00');
      expect(await snapshot(db), before);
    },
  );

  testWidgets(
    'UI-1 / WS-AC23 large amounts, Unicode, source notes and Completed remain usable at 320x640/2.5x',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await f.seedCategories();
      await f.income.save(
        IncomeItem(
          name: 'รายรับชื่อยาว 🍜 ' * 5,
          amount: Money.parse('92233720368547758.07'),
          notes: 'Keep all saved income notes',
        ),
      );
      final id = await f.expenses.save(
        ExpenseItem(
          name: 'เครื่องใช้ชื่อยาว 📱 ' * 5,
          amount: Money.parse('1000'),
          type: ExpenseType.installment,
          categoryId: f.root,
          subcategoryId: f.child,
          monthsRemaining: 0,
          notes: 'Keep all saved expense notes',
        ),
      );
      final before = await snapshot(db);
      await open(tester, scale: 2.5);
      await total(tester, 'income', '92,233,720,368,547,758.07');
      final income = find.byKey(const ValueKey('summary-income'));
      final expenses = find.byKey(const ValueKey('summary-expenses'));
      expect(
        tester.getTopLeft(income).dy,
        lessThan(tester.getTopLeft(expenses).dy),
      );
      final ui = ExpenseUiDriver(tester);
      await tester.scrollUntilVisible(
        find.text('Keep all saved income notes'),
        180,
        scrollable: ui.worksheetScroll,
      );
      expect(find.text('Keep all saved income notes'), findsOneWidget);
      await ui.expand(f.root, child: f.child);
      final row = find.byKey(ValueKey('expense-$id'));
      expect(
        find.descendant(of: row, matching: find.text('Completed')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('THB 1,000.00')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.text('Keep all saved expense notes'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.text('THB 1,000.00 × 0 months = THB 0.00'),
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byKey(ValueKey('expense-menu-$id')),
        180,
        scrollable: ui.worksheetScroll,
      );
      expect(
        find.byKey(ValueKey('expense-menu-$id')).hitTestable(),
        findsOneWidget,
      );
      expect(await snapshot(db), before);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'WS-RG21 floating save feedback does not block the final category header',
    (tester) async {
      await f.seedCategories();
      await open(tester);
      final ui = ExpenseUiDriver(tester);
      await ui.add();
      await ui.fields(name: 'Phone', amount: '500', root: 'ที่อยู่อาศัย');
      await ui.save();
      expect(find.byType(SnackBar), findsOneWidget);
      await ui.expand(f.otherRoot);
      final item = (await f.expenses.getAll()).single;
      final menu = find.byKey(ValueKey('expense-menu-${item.id}'));
      await tester.scrollUntilVisible(
        menu,
        180,
        scrollable: ui.worksheetScroll,
      );
      await tester.pumpAndSettle();
      expect(menu.hitTestable(), findsOneWidget);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('expense-name')))
            .controller!
            .text,
        'Phone',
      );
      expect((await f.expenses.getAll()).single.amount, Money.parse('500'));
      expect(tester.takeException(), isNull);
    },
  );
}
