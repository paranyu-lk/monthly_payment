import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/presentation/worksheet_theme.dart';
import 'package:monthly_payment/features/categories/domain/category_rules.dart';
import 'package:monthly_payment/features/categories/presentation/category_picker.dart';

import '../../../support/controlled_category_repository.dart';
import '../../../support/database_fixture.dart';

class PickerHost extends StatefulWidget {
  const PickerHost({
    super.key,
    this.initial = const CategorySelection(),
    this.enabled = true,
  });
  final CategorySelection initial;
  final bool enabled;
  @override
  State<PickerHost> createState() => PickerHostState();
}

class PickerHostState extends State<PickerHost> {
  final form = GlobalKey<FormState>();
  late CategorySelection selection = widget.initial;
  bool? valid;
  void change(CategorySelection value) => setState(() => selection = value);
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CategoryPicker(
              value: selection,
              onChanged: change,
              enabled: widget.enabled,
            ),
            FilledButton(
              onPressed: () =>
                  setState(() => valid = form.currentState!.validate()),
              child: const Text('Validate'),
            ),
          ],
        ),
      ),
    ),
  );
}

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

  Future<PickerHostState> open(
    WidgetTester tester, {
    CategorySelection initial = const CategorySelection(),
    bool enabled = true,
    bool settle = true,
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
          child: MaterialApp(
            theme: worksheetTheme(),
            home: PickerHost(initial: initial, enabled: enabled),
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return tester.state<PickerHostState>(find.byType(PickerHost));
  }

  Future<void> choose(WidgetTester tester, String key, String text) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'WS-AC17 no roots cannot pass validation and explains where to add one',
    (tester) async {
      final host = await open(tester);
      expect(
        find.text('Add a main category in Categories before selecting one.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Validate'));
      await tester.pumpAndSettle();
      expect(host.valid, isFalse);
      expect(find.text('Choose a valid main category.'), findsOneWidget);
    },
  );

  testWidgets('WS-AC09 root is required while its child is optional', (
    tester,
  ) async {
    await f.seedCategories();
    final host = await open(tester);
    await tester.tap(find.text('Validate'));
    await tester.pumpAndSettle();
    expect(host.valid, isFalse);
    await choose(tester, 'category-root', 'อาหาร');
    await tester.tap(find.text('Validate'));
    await tester.pumpAndSettle();
    expect(host.valid, isTrue);
    expect(host.selection.categoryId, f.root);
    expect(host.selection.subcategoryId, isNull);
  });

  testWidgets(
    'WS-RG07 shows only owned children and root change clears previous child',
    (tester) async {
      await f.seedCategories();
      final otherChild = await f.categories.create(
        'บิลบ้าน',
        parentId: f.otherRoot,
      );
      final host = await open(tester);
      await choose(tester, 'category-root', 'อาหาร');
      await tester.tap(find.byKey(const ValueKey('category-child')));
      await tester.pumpAndSettle();
      expect(find.text('อาหารทั่วไป'), findsWidgets);
      expect(find.text('บิลบ้าน'), findsNothing);
      await tester.tap(find.text('อาหารทั่วไป').last);
      await tester.pumpAndSettle();
      expect(host.selection.subcategoryId, f.child);
      await choose(tester, 'category-root', 'ที่อยู่อาศัย');
      expect(host.selection.subcategoryId, isNull);
      await choose(tester, 'category-child', 'บิลบ้าน');
      expect(host.selection.subcategoryId, otherChild);
      await choose(tester, 'category-child', 'No subcategory');
      expect(host.selection.subcategoryId, isNull);
    },
  );

  testWidgets(
    'WS-AC17 malformed incoming selections fail without dropdown assertions',
    (tester) async {
      await f.seedCategories();
      final wrong = await f.categories.create('อีกหมวด', parentId: f.otherRoot);
      final host = await open(
        tester,
        initial: CategorySelection(categoryId: f.root, subcategoryId: wrong),
      );
      await tester.tap(find.text('Validate'));
      await tester.pumpAndSettle();
      expect(host.valid, isFalse);
      expect(find.text('Choose a matching subcategory.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      host.change(const CategorySelection(categoryId: 9999));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Validate'));
      await tester.pumpAndSettle();
      expect(host.valid, isFalse);
      expect(find.text('Choose a valid main category.'), findsOneWidget);
    },
  );

  testWidgets(
    'WS-AC10 live rename updates labels; deleted selections must validate again',
    (tester) async {
      await f.seedCategories();
      final host = await open(
        tester,
        initial: CategorySelection(categoryId: f.root, subcategoryId: f.child),
      );
      await f.categories.rename(f.root, 'ชื่อใหม่');
      await tester.pumpAndSettle();
      expect(find.text('ชื่อใหม่'), findsOneWidget);
      await f.categories.delete(f.child);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Validate'));
      await tester.pumpAndSettle();
      expect(host.valid, isFalse);
      host.change(host.selection.withSubcategory(null));
      await tester.pumpAndSettle();
      await f.categories.delete(f.root);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Validate'));
      await tester.pumpAndSettle();
      expect(host.valid, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'WS-RG08 loading/error never bypass required validation and retry retains selection',
    (tester) async {
      await f.seedCategories();
      final gate = Completer<void>();
      repository.watchGate = gate;
      repository.failWatch = true;
      final host = await open(
        tester,
        initial: CategorySelection(categoryId: f.root),
        settle: false,
      );
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Validate'));
      await tester.pump();
      expect(host.valid, isFalse);
      expect(find.text('Wait for categories to load.'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Validate'));
      await tester.pumpAndSettle();
      expect(find.text('Could not load categories.'), findsOneWidget);
      repository.failWatch = false;
      await tester.tap(find.text('Retry loading categories'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Validate'));
      await tester.pumpAndSettle();
      expect(host.valid, isTrue);
      expect(host.selection.categoryId, f.root);
    },
  );

  testWidgets('WS-RG08 disabled picker cannot change selection', (
    tester,
  ) async {
    await f.seedCategories();
    final host = await open(
      tester,
      initial: CategorySelection(categoryId: f.root),
      enabled: false,
    );
    final root = tester.widget<DropdownButtonFormField<int>>(
      find.byKey(const ValueKey('category-root')),
    );
    final child = tester.widget<DropdownButtonFormField<int>>(
      find.byKey(const ValueKey('category-child')),
    );
    expect(root.onChanged, isNull);
    expect(child.onChanged, isNull);
    expect(host.selection.categoryId, f.root);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    repository.failWatch = true;
    await open(tester, enabled: false);
    expect(
      tester
          .widget<TextButton>(
            find.widgetWithText(TextButton, 'Retry loading categories'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets(
    'WS-AC23 picker supports narrow screens, Thai long names and 2.5x text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final root = await f.categories.create(
        'หมวดอาหารสำหรับสมาชิกทุกคนในครอบครัว',
      );
      final child = await f.categories.create(
        'อาหารทั่วไปและอาหารมื้อพิเศษประจำเดือน',
        parentId: root,
      );
      await open(
        tester,
        initial: CategorySelection(categoryId: root, subcategoryId: child),
        scale: 2.5,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('category-root')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
