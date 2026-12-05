import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/presentation/worksheet_theme.dart';
import 'package:monthly_payment/features/categories/presentation/category_management_page.dart';
import 'package:monthly_payment/features/categories/presentation/category_form_page.dart';

import '../../../support/controlled_category_repository.dart';
import '../../../support/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DatabaseFixture f;
  late ControlledCategoryRepository repository;

  setUp(() {
    db = memoryDatabase();
    f = DatabaseFixture(db);
    repository = ControlledCategoryRepository(f.categories);
  });
  tearDown(() => db.close());

  Future<void> open(
    WidgetTester tester, {
    bool home = false,
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          categoryRepositoryProvider.overrideWithValue(repository),
        ],
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: home
              ? const MonthlyPaymentApp()
              : MaterialApp(
                  theme: worksheetTheme(),
                  home: const CategoryManagementPage(),
                ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, int id, String action) async {
    await tester.ensureVisible(find.byKey(ValueKey('category-menu-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('category-menu-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  Future<void> name(WidgetTester tester, String value) async {
    await tester.enterText(find.byKey(const ValueKey('category-name')), value);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  testWidgets('WS-FR04 / AC01 empty category page is reachable from summary', (
    tester,
  ) async {
    await open(tester, home: true);
    await tester.tap(find.byTooltip('Manage categories'));
    await tester.pumpAndSettle();
    expect(find.text('Categories'), findsOneWidget);
    expect(
      find.text('No categories yet. Add a main category to get started.'),
      findsOneWidget,
    );
    expect(find.text('Add main category'), findsOneWidget);
    expect(await f.categories.getAll(), isEmpty);
  });

  testWidgets(
    'WS-FR04 creates and renames both levels; children cannot create a third level',
    (tester) async {
      await open(tester);
      await tester.tap(find.text('Add main category'));
      await tester.pumpAndSettle();
      await name(tester, '  อาหาร  ');
      final root = (await f.categories.getAll()).single;
      expect(find.text('อาหาร'), findsOneWidget);
      expect(find.text('Category saved.'), findsOneWidget);
      await menu(tester, root.id, 'Add subcategory');
      expect(find.text('Main category: อาหาร'), findsOneWidget);
      await name(tester, 'ทั่วไป');
      final child = (await f.categories.getAll()).last;
      expect(child.parentId, root.id);
      await tester.tap(find.byKey(ValueKey('category-menu-${child.id}')));
      await tester.pumpAndSettle();
      expect(find.text('Add subcategory'), findsNothing);
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      expect(find.text('Rename subcategory'), findsOneWidget);
      await name(tester, 'มื้อหลัก');
      expect(find.text('มื้อหลัก'), findsOneWidget);
      await menu(tester, root.id, 'Rename');
      expect(find.text('Rename main category'), findsOneWidget);
      await name(tester, 'อาหารใหม่');
      expect(find.text('อาหารใหม่'), findsOneWidget);
      expect((await f.categories.getAll()).last.parentId, root.id);
    },
  );

  testWidgets(
    'WS-AC17 empty name errors stay next to the field and do not write',
    (tester) async {
      await open(tester);
      await tester.tap(find.text('Add main category'));
      await tester.pumpAndSettle();
      await name(tester, '   ');
      expect(find.text('Enter a category name.'), findsOneWidget);
      expect(find.byType(CategoryFormPage), findsOneWidget);
      expect(repository.creates, 0);
      expect(await f.categories.getAll(), isEmpty);
    },
  );

  testWidgets(
    'WS-RG08 failed save retains input; retry succeeds with no false success',
    (tester) async {
      repository.failWrites = true;
      await open(tester);
      await tester.tap(find.text('Add main category'));
      await tester.pumpAndSettle();
      await name(tester, 'อาหารเดิม');
      expect(
        find.text('Could not save the category. Try again.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('category-name')))
            .controller!
            .text,
        'อาหารเดิม',
      );
      expect(find.text('Category saved.'), findsNothing);
      expect(await f.categories.getAll(), isEmpty);
      repository.failWrites = false;
      await name(tester, 'อาหารใหม่');
      expect((await f.categories.getAll()).single.name, 'อาหารใหม่');
      expect(find.byType(CategoryFormPage), findsNothing);
    },
  );

  testWidgets(
    'WS-RG08 pending save prevents duplicate submits and back navigation',
    (tester) async {
      final gate = Completer<void>();
      repository.writeGate = gate;
      await open(tester);
      await tester.tap(find.text('Add main category'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('category-name')),
        'อาหาร',
      );
      final submit = tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const ValueKey('category-name')),
              matching: find.byType(TextField),
            ),
          )
          .onSubmitted!;
      await tester.tap(find.text('Save'));
      await tester.pump();
      submit('อาหาร');
      await tester.pump();
      expect(repository.creates, 1);
      expect(find.text('Saving'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Category saved.'), findsNothing);
      await tester.pageBack();
      await tester.pump();
      expect(find.byType(CategoryFormPage), findsOneWidget);
      expect(find.text('Discard changes?'), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect((await f.categories.getAll()), hasLength(1));
      expect(find.byType(CategoryFormPage), findsNothing);
    },
  );

  testWidgets(
    'WS-RG08 dirty back supports continue, discard and unchanged immediate back',
    (tester) async {
      await open(tester);
      await tester.tap(find.text('Add main category'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      await tester.tap(find.text('Add main category'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('category-name')),
        'ยังไม่บันทึก',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('category-name')))
            .controller!
            .text,
        'ยังไม่บันทึก',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard changes'));
      await tester.pumpAndSettle();
      expect(find.byType(CategoryFormPage), findsNothing);
      expect(await f.categories.getAll(), isEmpty);
    },
  );

  testWidgets(
    'WS-AC10 confirmation cancel preserves data; unused delete succeeds',
    (tester) async {
      final id = await f.categories.create('ลบได้');
      await open(tester);
      await menu(tester, id, 'Delete category');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.deletes, 0);
      expect(find.text('ลบได้'), findsOneWidget);
      await menu(tester, id, 'Delete category');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete category'));
      await tester.pumpAndSettle();
      expect(find.text('ลบได้'), findsNothing);
      expect(find.text('Category deleted.'), findsOneWidget);
      expect(await f.categories.getAll(), isEmpty);
    },
  );

  testWidgets(
    'WS-AC10 child and financial references show useful refusal without losing Completed data',
    (tester) async {
      await f.seedCategories();
      final paid = await f.expenses.save(
        f.expense(
          subcategoryId: f.child,
          amount: Money.parse('1720'),
          type: ExpenseType.installment,
          monthsRemaining: 0,
        ),
      );
      await open(tester);
      for (final id in [f.root, f.child]) {
        await menu(tester, id, 'Delete category');
        await tester.tap(find.widgetWithText(FilledButton, 'Delete category'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Remove those references before deleting it.'),
          findsWidgets,
        );
      }
      expect(await f.categories.getAll(), hasLength(3));
      expect((await f.expenses.getById(paid))!.amount, Money.parse('1720'));
      expect((await f.expenses.getById(paid))!.isCompleted, isTrue);
    },
  );

  testWidgets(
    'WS-RG08 pending deletion reports progress and disables duplicate actions',
    (tester) async {
      final id = await f.categories.create('ลบได้');
      final gate = Completer<void>();
      repository.writeGate = gate;
      await open(tester);
      await menu(tester, id, 'Delete category');
      await tester.tap(find.widgetWithText(FilledButton, 'Delete category'));
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(repository.deletes, 1);
      expect(
        tester
            .widget<PopupMenuButton>(find.byKey(ValueKey('category-menu-$id')))
            .enabled,
        isFalse,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Add main category'),
            )
            .onPressed,
        isNull,
      );
      expect(find.text('Category deleted.'), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('ลบได้'), findsNothing);
      expect(find.text('Category deleted.'), findsOneWidget);
      expect(repository.deletes, 1);
    },
  );

  testWidgets('WS-RG08 latest refusal replaces queued success messages', (
    tester,
  ) async {
    await f.seedCategories();
    await open(tester);
    await menu(tester, f.root, 'Rename');
    await name(tester, 'อาหารใหม่');
    await menu(tester, f.child, 'Rename');
    await name(tester, 'มื้อหลัก');
    await menu(tester, f.root, 'Delete category');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete category'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Remove those references before deleting it.'),
      findsOneWidget,
    );
    expect(find.text('Category saved.'), findsNothing);
  });

  testWidgets('WS-RG08 failed deletion leaves row and no success message', (
    tester,
  ) async {
    final id = await f.categories.create('ยังอยู่');
    repository.failWrites = true;
    await open(tester);
    await menu(tester, id, 'Delete category');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete category'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not delete the category. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Category deleted.'), findsNothing);
    expect(find.text('ยังอยู่'), findsOneWidget);
    expect(await f.categories.getAll(), hasLength(1));
  });

  testWidgets(
    'WS-RG08 loading and retry use real categories after read failure',
    (tester) async {
      await f.categories.create('อาหาร');
      repository.failWatch = true;
      await open(tester);
      expect(find.text('Could not load categories.'), findsOneWidget);
      repository.failWatch = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('อาหาร'), findsOneWidget);
    },
  );

  testWidgets(
    'WS-AC23 category list and form wrap long Thai names at 2.5x text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final id = await f.categories.create(
        'หมวดอาหารประจำเดือนและอาหารสำหรับครอบครัว',
      );
      await open(tester, scale: 2.5);
      expect(tester.takeException(), isNull);
      await menu(tester, id, 'Rename');
      expect(tester.takeException(), isNull);
      await tester.enterText(
        find.byKey(const ValueKey('category-name')),
        'อาหารใหม่',
      );
      await tester.ensureVisible(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect((await f.categories.getAll()).single.name, 'อาหารใหม่');
      expect(tester.takeException(), isNull);
    },
  );
}
