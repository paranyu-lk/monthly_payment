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
}
