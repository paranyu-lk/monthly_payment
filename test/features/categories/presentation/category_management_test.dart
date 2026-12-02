import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/app.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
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
              : const MaterialApp(home: CategoryManagementPage()),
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
    await tester.tap(find.text('บันทึก'));
    await tester.pumpAndSettle();
  }

  testWidgets('FR03 / AC01 empty category page is reachable from summary', (
    tester,
  ) async {
    await open(tester, home: true);
    await tester.tap(find.byTooltip('จัดการหมวดหมู่'));
    await tester.pumpAndSettle();
    expect(find.text('หมวดหมู่'), findsOneWidget);
    expect(find.text('ยังไม่มีหมวดหมู่ เริ่มจากเพิ่มหมวดใหญ่'), findsOneWidget);
    expect(find.text('เพิ่มหมวดใหญ่'), findsOneWidget);
    expect(await f.categories.getAll(), isEmpty);
  });

  testWidgets(
    'FR03 creates and renames both levels; children cannot create a third level',
    (tester) async {
      await open(tester);
      await tester.tap(find.text('เพิ่มหมวดใหญ่'));
      await tester.pumpAndSettle();
      await name(tester, '  อาหาร  ');
      final root = (await f.categories.getAll()).single;
      expect(find.text('อาหาร'), findsOneWidget);
      expect(find.text('บันทึกหมวดแล้ว'), findsOneWidget);
      await menu(tester, root.id, 'เพิ่มหมวดย่อย');
      expect(find.text('หมวดใหญ่: อาหาร'), findsOneWidget);
      await name(tester, 'ทั่วไป');
      final child = (await f.categories.getAll()).last;
      expect(child.parentId, root.id);
      await tester.tap(find.byKey(ValueKey('category-menu-${child.id}')));
      await tester.pumpAndSettle();
      expect(find.text('เพิ่มหมวดย่อย'), findsNothing);
      await tester.tap(find.text('แก้ชื่อ'));
      await tester.pumpAndSettle();
      expect(find.text('แก้ชื่อหมวดย่อย'), findsOneWidget);
      await name(tester, 'มื้อหลัก');
      expect(find.text('มื้อหลัก'), findsOneWidget);
      await menu(tester, root.id, 'แก้ชื่อ');
      expect(find.text('แก้ชื่อหมวดใหญ่'), findsOneWidget);
      await name(tester, 'อาหารใหม่');
      expect(find.text('อาหารใหม่'), findsOneWidget);
      expect((await f.categories.getAll()).last.parentId, root.id);
    },
  );

  testWidgets(
    'AC25 empty name errors stay next to the field and do not write',
    (tester) async {
      await open(tester);
      await tester.tap(find.text('เพิ่มหมวดใหญ่'));
      await tester.pumpAndSettle();
      await name(tester, '   ');
      expect(find.text('กรอกชื่อหมวด'), findsOneWidget);
      expect(find.byType(CategoryFormPage), findsOneWidget);
      expect(repository.creates, 0);
      expect(await f.categories.getAll(), isEmpty);
    },
  );

  testWidgets(
    'RG13 failed save retains input; retry succeeds with no false success',
    (tester) async {
      repository.failWrites = true;
      await open(tester);
      await tester.tap(find.text('เพิ่มหมวดใหญ่'));
      await tester.pumpAndSettle();
      await name(tester, 'อาหารเดิม');
      expect(find.text('บันทึกหมวดไม่สำเร็จ โปรดลองอีกครั้ง'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('category-name')))
            .controller!
            .text,
        'อาหารเดิม',
      );
      expect(find.text('บันทึกหมวดแล้ว'), findsNothing);
      expect(await f.categories.getAll(), isEmpty);
      repository.failWrites = false;
      await name(tester, 'อาหารใหม่');
      expect((await f.categories.getAll()).single.name, 'อาหารใหม่');
      expect(find.byType(CategoryFormPage), findsNothing);
    },
  );

  testWidgets(
    'RG13 pending save prevents duplicate submits and back navigation',
    (tester) async {
      final gate = Completer<void>();
      repository.writeGate = gate;
      await open(tester);
      await tester.tap(find.text('เพิ่มหมวดใหญ่'));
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
      await tester.tap(find.text('บันทึก'));
      await tester.pump();
      submit('อาหาร');
      await tester.pump();
      expect(repository.creates, 1);
      expect(find.text('กำลังบันทึก'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('บันทึกหมวดแล้ว'), findsNothing);
      await tester.pageBack();
      await tester.pump();
      expect(find.byType(CategoryFormPage), findsOneWidget);
      expect(find.text('ทิ้งการแก้ไขหรือไม่?'), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect((await f.categories.getAll()), hasLength(1));
      expect(find.byType(CategoryFormPage), findsNothing);
    },
  );

  testWidgets(
    'RG13 dirty back supports continue, discard and unchanged immediate back',
    (tester) async {
      await open(tester);
      await tester.tap(find.text('เพิ่มหมวดใหญ่'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('ทิ้งการแก้ไขหรือไม่?'), findsNothing);
      await tester.tap(find.text('เพิ่มหมวดใหญ่'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('category-name')),
        'ยังไม่บันทึก',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('ทิ้งการแก้ไขหรือไม่?'), findsOneWidget);
      await tester.tap(find.text('แก้ไขต่อ'));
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
      await tester.tap(find.text('ทิ้งการแก้ไข'));
      await tester.pumpAndSettle();
      expect(find.byType(CategoryFormPage), findsNothing);
      expect(await f.categories.getAll(), isEmpty);
    },
  );

  testWidgets(
    'AC26 confirmation cancel preserves data; unused delete succeeds',
    (tester) async {
      final id = await f.categories.create('ลบได้');
      await open(tester);
      await menu(tester, id, 'ลบหมวด');
      await tester.tap(find.text('ยกเลิก'));
      await tester.pumpAndSettle();
      expect(repository.deletes, 0);
      expect(find.text('ลบได้'), findsOneWidget);
      await menu(tester, id, 'ลบหมวด');
      await tester.tap(find.widgetWithText(FilledButton, 'ลบหมวด'));
      await tester.pumpAndSettle();
      expect(find.text('ลบได้'), findsNothing);
      expect(find.text('ลบหมวดแล้ว'), findsOneWidget);
      expect(await f.categories.getAll(), isEmpty);
    },
  );

  testWidgets(
    'AC26 child and financial references show useful refusal without losing paid data',
    (tester) async {
      await f.seedCategories();
      final paid = await f.expenses.save(
        f.expense(
          subcategoryId: f.child,
          actual: Money.parse('1720'),
          paidOn: LocalDate(2027, 2, 1),
        ),
      );
      await open(tester);
      for (final id in [f.root, f.child]) {
        await menu(tester, id, 'ลบหมวด');
        await tester.tap(find.widgetWithText(FilledButton, 'ลบหมวด'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('กรุณาจัดการรายการอ้างอิงก่อนลบ'),
          findsWidgets,
        );
      }
      expect(await f.categories.getAll(), hasLength(3));
      expect((await f.expenses.getById(paid))!.actual, Money.parse('1720'));
      expect((await f.expenses.getById(paid))!.isPaid, isTrue);
    },
  );

  testWidgets(
    'RG13 pending deletion reports progress and disables duplicate actions',
    (tester) async {
      final id = await f.categories.create('ลบได้');
      final gate = Completer<void>();
      repository.writeGate = gate;
      await open(tester);
      await menu(tester, id, 'ลบหมวด');
      await tester.tap(find.widgetWithText(FilledButton, 'ลบหมวด'));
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
              find.widgetWithText(FilledButton, 'เพิ่มหมวดใหญ่'),
            )
            .onPressed,
        isNull,
      );
      expect(find.text('ลบหมวดแล้ว'), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('ลบได้'), findsNothing);
      expect(find.text('ลบหมวดแล้ว'), findsOneWidget);
      expect(repository.deletes, 1);
    },
  );

  testWidgets('RG20 latest refusal replaces queued success messages', (
    tester,
  ) async {
    await f.seedCategories();
    await open(tester);
    await menu(tester, f.root, 'แก้ชื่อ');
    await name(tester, 'อาหารใหม่');
    await menu(tester, f.child, 'แก้ชื่อ');
    await name(tester, 'มื้อหลัก');
    await menu(tester, f.root, 'ลบหมวด');
    await tester.tap(find.widgetWithText(FilledButton, 'ลบหมวด'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('กรุณาจัดการรายการอ้างอิงก่อนลบ'),
      findsOneWidget,
    );
    expect(find.text('บันทึกหมวดแล้ว'), findsNothing);
  });

  testWidgets('RG13 failed deletion leaves row and no success message', (
    tester,
  ) async {
    final id = await f.categories.create('ยังอยู่');
    repository.failWrites = true;
    await open(tester);
    await menu(tester, id, 'ลบหมวด');
    await tester.tap(find.widgetWithText(FilledButton, 'ลบหมวด'));
    await tester.pumpAndSettle();
    expect(find.text('ลบหมวดไม่สำเร็จ โปรดลองอีกครั้ง'), findsOneWidget);
    expect(find.text('ลบหมวดแล้ว'), findsNothing);
    expect(find.text('ยังอยู่'), findsOneWidget);
    expect(await f.categories.getAll(), hasLength(1));
  });

  testWidgets('RG13 loading and retry use real categories after read failure', (
    tester,
  ) async {
    await f.categories.create('อาหาร');
    repository.failWatch = true;
    await open(tester);
    expect(find.text('โหลดหมวดหมู่ไม่สำเร็จ'), findsOneWidget);
    repository.failWatch = false;
    await tester.tap(find.text('ลองอีกครั้ง'));
    await tester.pumpAndSettle();
    expect(find.text('อาหาร'), findsOneWidget);
  });

  testWidgets('RG15 category list and form wrap long Thai names at 2.5x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final id = await f.categories.create(
      'หมวดอาหารประจำเดือนและอาหารสำหรับครอบครัว',
    );
    await open(tester, scale: 2.5);
    expect(tester.takeException(), isNull);
    await menu(tester, id, 'แก้ชื่อ');
    expect(tester.takeException(), isNull);
    await tester.enterText(
      find.byKey(const ValueKey('category-name')),
      'อาหารใหม่',
    );
    await tester.ensureVisible(find.text('บันทึก'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('บันทึก'));
    await tester.pumpAndSettle();
    expect((await f.categories.getAll()).single.name, 'อาหารใหม่');
    expect(tester.takeException(), isNull);
  });
}
