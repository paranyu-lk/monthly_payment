import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/data/legacy_categories.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';

import '../../test/support/database_fixture.dart';
import '../../test/support/expense_ui_driver.dart';
import '../../test/support/legacy_fixture.dart';
import '../../test/support/persistence_fixture.dart';
import 'protocol.dart';

final class PauseImport extends QueryInterceptor {
  final entered = Completer<Map<String, Object?>>();
  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    final id = await executor.runInsert(statement, args);
    if (statement.startsWith('INSERT INTO "categories"') &&
        !entered.isCompleted) {
      entered.complete({
        'uncommittedCategories': (await executor.runSelect(
          'SELECT count(*) AS n FROM categories',
          [],
        )).single['n'],
        'markerRows': (await executor.runSelect(
          'SELECT count(*) AS n FROM worksheet_initialization',
          [],
        )).single['n'],
      });
      await Completer<void>().future;
    }
    return id;
  }
}

final class PauseCommit implements UnitOfWork {
  PauseCommit(this.db);
  final AppDatabase db;
  bool armed = false;
  final entered = Completer<Map<String, Object?>>();
  @override
  Future<T> run<T>(Future<T> Function() body) => db.transaction(() async {
    final result = await body();
    if (armed && result is int && !entered.isCompleted) {
      entered.complete({
        'uncommittedIncomeRows':
            (await db
                    .customSelect('SELECT count(*) AS n FROM income_items')
                    .getSingle())
                .data['n'],
      });
      await Completer<void>().future;
    }
    return result;
  });
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = DenyHttp();
  testWidgets(
    'WS-AC18-22 / WS-AC24 upgrade, abrupt process termination and offline relaunch',
    (tester) async {
      final files = await AcceptanceFiles.read();
      try {
        expect(() => HttpClient(), throwsA(isA<SocketException>()));
        final expectedLegacy = jsonDecode(
          await files.file('legacy_expected.json').readAsString(),
        ) as Map<String, dynamic>;
        Future<void> legacyUnchanged() async {
          expect(await legacySnapshot(files.directory), expectedLegacy['rows']);
          expect(
            base64Encode(
              await files.file('monthly_payment.sqlite').readAsBytes(),
            ),
            expectedLegacy['bytes'],
          );
        }

        if (files.phase == 'interrupt') {
          final pause = PauseImport();
          final db = AppDatabase(
            NativeDatabase.createInBackground(
              files.file('worksheet_calculator.sqlite'),
            ).interceptWith(pause),
            legacyCategories: () =>
                readLegacyCategories(files.file('monthly_payment.sqlite').path),
          );
          unawaited(db.ready());
          final details = await pause.entered.future;
          expect(details['uncommittedCategories'], 1);
          expect(details['markerRows'], 0);
          await files.report('paused', details: details);
          await Completer<void>().future;
          return;
        }
        final db = AppDatabase.open(directory: () async => files.directory);
        if (files.phase == 'prepare') {
          // The production connection performs SQLite crash recovery before
          // initialization retries the interrupted import.
          expect(
            (await db
                    .customSelect('SELECT count(*) AS n FROM categories')
                    .getSingle())
                .data['n'],
            0,
          );
          expect(
            (await db
                    .customSelect(
                      'SELECT count(*) AS n FROM worksheet_initialization',
                    )
                    .getSingle())
                .data['n'],
            0,
          );
        }
        final f = DatabaseFixture(db);
        final pending = PauseCommit(db);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              if (files.phase == 'pending')
                unitOfWorkProvider.overrideWithValue(pending),
            ],
            child: MediaQuery(
              data: MediaQueryData(
                textScaler: TextScaler.linear(
                  (files.command['scale'] as num?)?.toDouble() ?? 1,
                ),
              ),
              child: const MonthlyPaymentApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final ui = ExpenseUiDriver(tester);
        Future<void> income(
          String name,
          String amount, {
          String notes = '',
        }) async {
          await ui.total(
            'income',
            (await worksheetService(f).summary()).income.format(),
          );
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
          await tester.ensureVisible(
            find.byKey(const ValueKey('income-notes')),
          );
          await tester.enterText(
            find.byKey(const ValueKey('income-notes')),
            notes,
          );
          if (files.phase == 'pending') pending.armed = true;
          await ui.tapSave(formKey: 'income-form-scroll');
          if (files.phase == 'pending') {
            await tester.pump();
            final uncommitted = await pending.entered.future;
            await tester.pump();
            expect(find.text('Saving'), findsOneWidget);
            expect(find.text('Income saved.'), findsNothing);
            expect(tester.takeException(), isNull);
            await files.report(
              'paused',
              details: {'pendingSave': true, ...uncommitted},
            );
            await Completer<void>().future;
          }
          await tester.pumpAndSettle();
          await ui.waitFor(find.byKey(const ValueKey('worksheet-scroll')));
        }

        if (files.phase == 'prepare') {
          expect((await f.categories.getAll()).map((r) => r.id), [10, 20, 30]);
          expect(await f.income.getAll(), isEmpty);
          expect(await f.expenses.getAll(), isEmpty);
          await ui.total('income', '0.00');
          await ui.total('expenses', '0.00');
          await ui.total('balance', '0.00');
          await f.categories.delete(30);
          await f.categories.create('Housing');
          final installments = await f.categories.create('Installments');
          await f.categories.create('Large meals', parentId: 20);
          await f.categories.create('Finished', parentId: installments);
          await income('Salary เงินเดือน', '30000', notes: 'รายรับ 🍜');
          await income('Extra income', '2000');
          for (final (name, amount) in [
            ('Zero', '0'),
            ('Satang A', '0.10'),
            ('Satang B', '0.20'),
          ]) {
            await income(name, amount);
          }
          for (final (name, amount, root, child, months)
              in <(String, String, String, String?, String?)>[
                ('Rent', '8000', 'Housing', null, null),
                ('General food', '4000', 'อาหาร', 'มื้อหลัก 🍜', null),
                ('Large meals', '2000', 'อาหาร', 'Large meals', null),
                ('Phone โทรศัพท์', '2000', 'Installments', null, '6'),
                ('Finished item', '1000', 'Installments', 'Finished', '0'),
                ('Zero regular', '0', 'อาหาร', null, null),
                ('Expense satang A', '0.10', 'อาหาร', 'มื้อหลัก 🍜', null),
                ('Expense satang B', '0.20', 'อาหาร', 'มื้อหลัก 🍜', null),
              ]) {
            await ui.add();
            await ui.fields(
              name: name,
              amount: amount,
              root: root,
              child: child,
              months: months,
              notes: 'เก็บข้อมูลข้าม process 🍜',
            );
            await ui.save();
          }
          await files
              .file('worksheet_expected.json')
              .writeAsString(await snapshot(db), flush: true);
        } else {
          final expected = await files
              .file(
                files.phase == 'verify'
                    ? 'worksheet_expected.json'
                    : 'worksheet_edited.json',
              )
              .readAsString();
          expect(await snapshot(db), expected);
          expect(
            (await f.expenses.getAll())
                .singleWhere((e) => e.name == 'Finished item')
                .isCompleted,
            isTrue,
          );
          expect(
            (await f.expenses.getAll())
                .singleWhere((e) => e.name == 'Phone โทรศัพท์')
                .monthsRemaining,
            files.phase == 'verify' ? 6 : 5,
          );
          if (files.phase == 'pending') {
            await income('UNCOMMITTED must disappear', '999');
          }
          if (files.phase == 'verify') {
            final financialBefore =
                jsonDecode(await snapshot(db)) as Map<String, dynamic>;
            final finished = (await f.expenses.getAll()).singleWhere(
              (e) => e.name == 'Finished item',
            );
            await tester.tap(find.byTooltip('Manage categories'));
            await tester.pumpAndSettle();
            Future<void> categoryAction(int id, String action) async {
              await tester.scrollUntilVisible(
                find.text('Add main category'),
                -200,
              );
              await tester.pumpAndSettle();
              final menu = find.byKey(ValueKey('category-menu-$id'));
              await tester.scrollUntilVisible(menu, 180);
              await tester.pumpAndSettle();
              await tester.tap(menu);
              await tester.pumpAndSettle();
              await tester.tap(find.text(action));
              await tester.pumpAndSettle();
            }

            await tester.tap(find.text('Add main category'));
            await tester.pumpAndSettle();
            await tester.enterText(
              find.byKey(const ValueKey('category-name')),
              'Unused after restart',
            );
            await tester.tap(find.text('Save'));
            await tester.pumpAndSettle();
            final unused = (await f.categories.getAll())
                .singleWhere((c) => c.name == 'Unused after restart')
                .id;
            await categoryAction(20, 'Rename');
            await tester.enterText(
              find.byKey(const ValueKey('category-name')),
              'Food อาหาร',
            );
            await tester.tap(find.text('Save'));
            await tester.pumpAndSettle();
            await categoryAction(unused, 'Delete category');
            await tester.tap(find.text('Cancel'));
            await tester.pumpAndSettle();
            expect(
              (await f.categories.getAll()).any((c) => c.id == unused),
              isTrue,
            );
            await categoryAction(unused, 'Delete category');
            await tester.tap(
              find.widgetWithText(FilledButton, 'Delete category'),
            );
            await tester.pumpAndSettle();
            await categoryAction(finished.subcategoryId!, 'Delete category');
            await tester.tap(
              find.widgetWithText(FilledButton, 'Delete category'),
            );
            await tester.pumpAndSettle();
            await ui.waitFor(
              find.textContaining(
                'Remove those references before deleting it.',
              ),
            );
            final financialAfter =
                jsonDecode(await snapshot(db)) as Map<String, dynamic>;
            for (final table in ['income_items', 'expense_items']) {
              expect(financialAfter[table], financialBefore[table]);
            }
            expect(
              (await f.categories.getAll()).any((c) => c.id == unused),
              isFalse,
            );
            await tester.pageBack();
            await tester.pumpAndSettle();
            final salary = (await f.income.getAll()).first;
            await ui.total('income', '32,000.30');
            await tester.scrollUntilVisible(
              find.byKey(ValueKey('income-menu-${salary.id}')),
              180,
              scrollable: ui.worksheetScroll,
            );
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(ValueKey('income-menu-${salary.id}')));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Edit'));
            await tester.pumpAndSettle();
            await tester.enterText(
              find.byKey(const ValueKey('income-amount')),
              '31000',
            );
            await ui.tapSave(formKey: 'income-form-scroll');
            await tester.pumpAndSettle();
            await ui.waitFor(find.byKey(const ValueKey('worksheet-scroll')));
            final phone = (await f.expenses.getAll()).singleWhere(
              (e) => e.name == 'Phone โทรศัพท์',
            );
            await ui.action(phone.id!, phone.categoryId, 'Edit');
            await ui.enter('expense-months', '5');
            await ui.enter('expense-notes', 'แก้หลังเปิดใหม่ 🍜');
            await ui.save();
            await files
                .file('worksheet_edited.json')
                .writeAsString(await snapshot(db), flush: true);
          }
        }
        await ui.total(
          'income',
          files.phase == 'prepare' ? '32,000.30' : '33,000.30',
        );
        await ui.total('expenses', '16,000.30');
        await ui.total(
          'balance',
          files.phase == 'prepare' ? '16,000.00' : '17,000.00',
        );
        await ui.groupTotal(20, '6,000.30');
        final installments = (await f.categories.getAll())
            .singleWhere((c) => c.name == 'Installments')
            .id;
        final finished = (await f.expenses.getAll()).singleWhere(
          (e) => e.name == 'Finished item',
        );
        await ui.expand(installments, child: finished.subcategoryId);
        await tester.scrollUntilVisible(
          find.text('Completed'),
          180,
          scrollable: ui.worksheetScroll,
        );
        expect(find.text('Completed'), findsOneWidget);
        expect(find.byType(DatePickerDialog), findsNothing);
        expect(
          (await f.income.getAll()).any(
            (e) => e.name == 'UNCOMMITTED must disappear',
          ),
          isFalse,
        );
        await legacyUnchanged();
        expect(tester.takeException(), isNull);
        // Intentionally do not close/dispose: the host kills this live process.
        await files.report(
          'complete',
          details: {
            'incomeCount': (await f.income.getAll()).length,
            'expenseCount': (await f.expenses.getAll()).length,
            'phoneMonths': (await f.expenses.getAll())
                .singleWhere((e) => e.name == 'Phone โทรศัพท์')
                .monthsRemaining,
            'snapshot': await snapshot(db),
          },
        );
        await Completer<void>().future;
      } on Object catch (error, stack) {
        await files.report(
          'failed',
          details: {'error': '$error', 'stack': '$stack'},
        );
        rethrow;
      }
    },
  );
}
