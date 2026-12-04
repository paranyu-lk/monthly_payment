import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/features/income/presentation/income_form_page.dart';

import '../../../support/controlled_income_repository.dart';
import '../../../support/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DatabaseFixture f;
  late ControlledIncomeRepository income;
  setUp(() {
    db = memoryDatabase();
    f = DatabaseFixture(db);
    income = ControlledIncomeRepository(f.income);
  });
  tearDown(() => db.close());
  Future<void> open(
    WidgetTester tester, {
    double scale = 1,
    EdgeInsets keyboard = EdgeInsets.zero,
  }) async {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          incomeRepositoryProvider.overrideWithValue(income),
        ],
        child: MediaQuery(
          data: MediaQueryData(
            textScaler: TextScaler.linear(scale),
            viewInsets: keyboard,
          ),
          child: const MonthlyPaymentApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> add(WidgetTester tester) async {
    await tester.scrollUntilVisible(find.text('Add income'), 150);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add income'));
    await tester.pumpAndSettle();
  }

  Future<void> fields(
    WidgetTester tester,
    String name,
    String amount, {
    String notes = '',
  }) async {
    await tester.enterText(find.byKey(const ValueKey('income-name')), name);
    await tester.enterText(find.byKey(const ValueKey('income-amount')), amount);
    if (notes.isNotEmpty) {
      await tester.enterText(find.byKey(const ValueKey('income-notes')), notes);
    }
  }

  Future<void> save(WidgetTester tester) async {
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

  Future<void> menu(WidgetTester tester, int id, String action) async {
    final key = find.byKey(ValueKey('income-menu-$id'));
    await tester.scrollUntilVisible(
      key,
      150,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('worksheet-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(key);
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  Future<void> total(WidgetTester tester, String key, String amount) async {
    final card = find.byKey(ValueKey('summary-$key'));
    await tester.scrollUntilVisible(card, -100);
    expect(
      find.descendant(of: card, matching: find.text('THB $amount')),
      findsOneWidget,
    );
  }

  testWidgets('WS-RG08 repeated Add income opens only one form', (
    tester,
  ) async {
    await open(tester);
    await tester.scrollUntilVisible(find.text('Add income'), 150);
    final action = tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Add income'))
        .onPressed!;
    action();
    action();
    await tester.pumpAndSettle();
    expect(find.byType(IncomeFormPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(IncomeFormPage), findsNothing);
    expect(find.byKey(const ValueKey('summary-income')), findsOneWidget);
  });

  testWidgets(
    'WS-AC02 income add/edit/delete computes 30000 + 2000 and persists notes and Unicode',
    (tester) async {
      await open(tester);
      await add(tester);
      await fields(
        tester,
        '  Salary เงินเดือน  ',
        '30000',
        notes: 'Original 🍜',
      );
      await save(tester);
      expect(find.text('Income saved.'), findsOneWidget);
      final salary = (await f.income.getAll()).single;
      expect(salary.name, 'Salary เงินเดือน');
      expect(salary.notes, 'Original 🍜');
      await add(tester);
      await fields(tester, 'Extra income', '2000');
      await save(tester);
      await total(tester, 'income', '32,000.00');
      await total(tester, 'balance', '32,000.00');
      await menu(tester, salary.id!, 'Edit');
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('income-amount')))
            .controller!
            .text,
        '30000.00',
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('income-notes')))
            .controller!
            .text,
        'Original 🍜',
      );
      await fields(tester, 'Salary เงินเดือน', '31000');
      await save(tester);
      await total(tester, 'income', '33,000.00');
      await menu(tester, salary.id!, 'Delete');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await f.income.getAll(), hasLength(2));
      await menu(tester, salary.id!, 'Delete');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete income'));
      await tester.pumpAndSettle();
      expect(find.text('Income deleted.'), findsOneWidget);
      await total(tester, 'income', '2,000.00');
      expect(await f.income.getAll(), hasLength(1));
    },
  );

  testWidgets(
    'WS-AC14 explicit zero and satang add exactly to three summary cards',
    (tester) async {
      await open(tester);
      for (final amount in ['0', '0.10', '0.20']) {
        await add(tester);
        await fields(tester, 'Amount $amount', amount);
        await save(tester);
      }
      await total(tester, 'income', '0.30');
      await total(tester, 'expenses', '0.00');
      await total(tester, 'balance', '0.30');
      expect(await f.income.getAll(), hasLength(3));
    },
  );
  testWidgets(
    'WS-AC15 / WS-AC17 validation errors stay by fields and never save invalid data',
    (tester) async {
      await open(tester);
      await add(tester);
      await save(tester);
      expect(find.text('Enter an income name.'), findsOneWidget);
      expect(find.text('Enter an amount.'), findsOneWidget);
      for (final amount in [
        '-1',
        '1.111',
        '1e2',
        '1,000',
        '92233720368547758.08',
      ]) {
        await fields(tester, 'Income', amount);
        await save(tester);
        expect(find.byType(IncomeFormPage), findsOneWidget);
        expect(await f.income.getAll(), isEmpty);
      }
      await fields(tester, 'Income', '0');
      await save(tester);
      expect((await f.income.getAll()).single.amount, Money.zero);
    },
  );
  testWidgets(
    'WS-RG06 aggregate overflow is an amount error and retry preserves existing income',
    (tester) async {
      await f.income.save(
        f.incomeRecord(amount: Money.parse('92233720368547758.07')),
      );
      await open(tester);
      await add(tester);
      await fields(tester, 'Overflow', '0.01');
      await save(tester);
      expect(
        find.text(
          'The total exceeds the supported range. Enter a smaller amount.',
        ),
        findsOneWidget,
      );
      expect(await f.income.getAll(), hasLength(1));
      await tester.enterText(find.byKey(const ValueKey('income-amount')), '0');
      await save(tester);
      expect(await f.income.getAll(), hasLength(2));
    },
  );
  testWidgets(
    'WS-AC20 failed save keeps all inputs and shows no false success; retry succeeds',
    (tester) async {
      await open(tester);
      await add(tester);
      income.failWrites = true;
      await fields(tester, 'Kept name', '25.50', notes: 'Kept notes');
      await save(tester);
      expect(
        find.text(
          'Could not save the income. Your entries are kept. Try again.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Injected SQL'), findsNothing);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('income-amount')))
            .controller!
            .text,
        '25.50',
      );
      expect(find.text('Income saved.'), findsNothing);
      expect(await f.income.getAll(), isEmpty);
      income.failWrites = false;
      await save(tester);
      expect((await f.income.getAll()).single.notes, 'Kept notes');
    },
  );
  testWidgets(
    'WS-RG08 pending save prevents duplicate keyboard/button submissions and back',
    (tester) async {
      await open(tester);
      await add(tester);
      await fields(tester, 'Pending', '10');
      final gate = Completer<void>();
      income.writeGate = gate;
      final submit = tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const ValueKey('income-amount')),
              matching: find.byType(TextField),
            ),
          )
          .onSubmitted!;
      await tester.tap(find.text('Save'));
      await tester.pump();
      submit('10');
      await tester.pump();
      expect(income.saves, 1);
      expect(find.text('Saving'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Income saved.'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(IncomeFormPage), findsOneWidget);
      expect(find.text('Discard changes?'), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(await f.income.getAll(), hasLength(1));
    },
  );
  testWidgets(
    'WS-RG09 immediate dirty back, keep editing, discard and clean back preserve intent',
    (tester) async {
      await open(tester);
      await add(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(IncomeFormPage), findsNothing);
      await add(tester);
      await tester.enterText(
        find.byKey(const ValueKey('income-notes')),
        'Unsaved notes',
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(IncomeFormPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Discard changes'));
      await tester.pumpAndSettle();
      expect(await f.income.getAll(), isEmpty);
    },
  );
  testWidgets(
    'WS-AC20 pending deletion disables duplicate actions; failure retains row and totals',
    (tester) async {
      final id = await f.income.save(f.incomeRecord(amount: Money.parse('20')));
      await open(tester);
      await menu(tester, id, 'Delete');
      final gate = Completer<void>();
      income.writeGate = gate;
      income.failWrites = true;
      await tester.tap(find.widgetWithText(FilledButton, 'Delete income'));
      await tester.pump();
      expect(income.deletes, 1);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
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
              find.byKey(ValueKey('income-menu-$id')),
            )
            .enabled,
        isFalse,
      );
      gate.complete();
      await tester.pumpAndSettle();
      expect(
        find.text('Could not delete the income. Try again.'),
        findsOneWidget,
      );
      expect(await f.income.getAll(), hasLength(1));
      income.failWrites = false;
      await menu(tester, id, 'Delete');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete income'));
      await tester.pumpAndSettle();
      await total(tester, 'income', '0.00');
    },
  );
  testWidgets(
    'WS-AC20 stale edited record and stale delete report missing income without recreating it',
    (tester) async {
      final id = await f.income.save(f.incomeRecord());
      await open(tester);
      await menu(tester, id, 'Edit');
      await f.income.delete(id);
      await tester.pumpAndSettle();
      await save(tester);
      expect(
        find.text('This income no longer exists. Refresh the worksheet.'),
        findsOneWidget,
      );
      expect(await f.income.getAll(), isEmpty);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final next = await f.income.save(f.incomeRecord());
      await tester.pumpAndSettle();
      await menu(tester, next, 'Delete');
      await f.income.delete(next);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete income'));
      await tester.pumpAndSettle();
      expect(
        find.text('This income no longer exists. Refresh the worksheet.'),
        findsOneWidget,
      );
      expect(await f.income.getAll(), isEmpty);
    },
  );
  testWidgets(
    'WS-AC20 read error exposes manual retry and previously saved rows return',
    (tester) async {
      await f.income.save(f.incomeRecord());
      income.failReads = true;
      await open(tester);
      expect(
        find.text('Could not load worksheet. Your saved data is kept.'),
        findsOneWidget,
      );
      income.failReads = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('เงินเดือน'), findsOneWidget);
    },
  );
  testWidgets(
    'WS-AC23 / WS-RG16 recent success cannot obscure the next form Save at 2.5x',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await open(tester, scale: 2.5);
      await add(tester);
      await fields(
        tester,
        'เงินเดือนและรายรับเพิ่มเติมสำหรับครอบครัว 🍜',
        '30000.25',
        notes: 'หมายเหตุที่ยาวและยังคงอยู่',
      );
      await save(tester);
      expect(tester.takeException(), isNull);
      final row = (await f.income.getAll()).single;
      await menu(tester, row.id!, 'Edit');
      await tester.ensureVisible(find.byKey(const ValueKey('income-notes')));
      await tester.enterText(
        find.byKey(const ValueKey('income-notes')),
        'Changed',
      );
      await save(tester);
      expect(tester.takeException(), isNull);
      expect((await f.income.getAll()).single.notes, 'Changed');
    },
  );
  testWidgets(
    'WS-AC15 / WS-AC20 / WS-RG19 off-screen required income fields validate inline with keyboard and 2.5x text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await open(
        tester,
        scale: 2.5,
        keyboard: const EdgeInsets.only(bottom: 300),
      );
      await add(tester);
      await fields(
        tester,
        '',
        '10',
        notes: 'Long notes keeping the keyboard and a short viewport active',
      );
      await save(tester);
      expect(await f.income.getAll(), isEmpty);
      expect(find.text('Enter an income name.'), findsOneWidget);
      expect(
        find.text(
          'Could not save the income. Your entries are kept. Try again.',
        ),
        findsNothing,
      );
    },
  );
}
