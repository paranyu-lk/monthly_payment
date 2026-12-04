import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:sqlite3/sqlite3.dart';

import 'database_fixture.dart';
import 'expense_ui_driver.dart';
import 'persistence_fixture.dart';
import 'legacy_fixture.dart';

Future<void> expectStorageRetry(
  WidgetTester tester,
  Directory directory, {
  bool viaCategories = false,
}) async {
  final file = File('${directory.path}/worksheet_calculator.sqlite');
  AppDatabase open() =>
      AppDatabase(NativeDatabase(file), legacyCategories: () async => []);
  final seed = open();
  late String before;
  try {
    final f = DatabaseFixture(seed);
    await f.seedCategories();
    await f.income.save(f.incomeRecord(amount: Money.parse('10')));
    await f.expenses.save(f.expense(amount: Money.parse('1')));
    before = await snapshot(seed);
  } finally {
    await seed.close();
  }
  void version(int value) {
    final raw = sqlite3.open(file.path);
    try {
      raw.execute('PRAGMA user_version=$value');
    } finally {
      raw.close();
    }
  }

  version(99);
  final stores = <AppDatabase>[];
  try {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) {
            final db = open();
            stores.add(db);
            ref.onDispose(() => unawaited(db.close()));
            return db;
          }),
        ],
        child: const MonthlyPaymentApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Could not load worksheet. Your saved data is kept.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('summary-income')), findsNothing);
    if (viaCategories) {
      await tester.tap(find.byTooltip('Manage categories'));
      await tester.pumpAndSettle();
      expect(find.text('Could not load categories.'), findsOneWidget);
    }
    version(1); // Test-owned recovery; no application reset or migration.
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    if (viaCategories) {
      expect(
        find.text('อาหาร'),
        findsOneWidget,
        reason: 'Category retry must reopen the recovered store.',
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    expect(
      find.byKey(const ValueKey('worksheet-scroll')),
      findsOneWidget,
      reason: 'A recovered store must reload after Try again.',
    );
    final ui = ExpenseUiDriver(tester);
    await ui.total('income', '10.00');
    await ui.total('expenses', '1.00');
    await ui.total('balance', '9.00');
    expect(await snapshot(stores.last), before);
    expect(tester.takeException(), isNull);
  } finally {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    for (final db in stores) {
      await db.close();
    }
  }
}

Future<void> expectLegacyStorageRetry(
  WidgetTester tester,
  Directory directory,
) async {
  await createLegacyFixture(directory);
  final before = await legacySnapshot(directory);
  final file = File('${directory.path}/monthly_payment.sqlite');
  void version(int value) {
    final raw = sqlite3.open(file.path);
    try {
      raw.execute('PRAGMA user_version=$value');
    } finally {
      raw.close();
    }
  }

  version(99);
  final unsupportedBytes = await file.readAsBytes();
  final stores = <AppDatabase>[];
  try {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) {
            final db = AppDatabase.open(directory: () async => directory);
            stores.add(db);
            ref.onDispose(() => unawaited(db.close()));
            return db;
          }),
        ],
        child: const MonthlyPaymentApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Could not load worksheet. Your saved data is kept.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('summary-income')), findsNothing);
    expect(await file.readAsBytes(), unsupportedBytes);
    version(1);
    final recoveredBytes = await file.readAsBytes();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    final ui = ExpenseUiDriver(tester);
    await ui.total('income', '0.00');
    await ui.total('expenses', '0.00');
    final f = DatabaseFixture(stores.last);
    expect((await f.categories.getAll()).map((r) => r.id), [10, 20, 30]);
    expect(await f.income.getAll(), isEmpty);
    expect(await f.expenses.getAll(), isEmpty);
    expect(await legacySnapshot(directory), before);
    expect(await file.readAsBytes(), recoveredBytes);
    expect(tester.takeException(), isNull);
  } finally {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    for (final db in stores) {
      await db.close();
    }
  }
}
