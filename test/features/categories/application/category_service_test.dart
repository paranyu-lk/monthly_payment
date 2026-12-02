import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:monthly_payment/features/categories/application/category_service.dart';
import 'package:monthly_payment/features/categories/domain/category_rules.dart';

import '../../../support/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DatabaseFixture f;
  late CategoryService service;
  Matcher failure(CategoryFailureCode code) => throwsA(
    isA<CategoryFailure>().having((error) => error.code, 'code', code),
  );

  setUp(() async {
    db = memoryDatabase();
    f = DatabaseFixture(db);
    service = CategoryService(f.categories, f.work);
    await f.seedCategories();
  });
  tearDown(() => db.close());

  test('FR03 service creates both levels and accepts duplicate names and literal quotes', () async {
    final root = await service.create('  อาหารใหม่  ');
    final child = await service.create("อาหาร 'พิเศษ' 🍜", parentId: root);
    await service.create('อาหารใหม่');
    final rows = await f.categories.getAll();
    expect(rows.singleWhere((row) => row.id == root).name, 'อาหารใหม่');
    expect(rows.singleWhere((row) => row.id == child).parentId, root);
    expect(rows.singleWhere((row) => row.id == child).name, "อาหาร 'พิเศษ' 🍜");
    expect(rows.where((row) => row.name == 'อาหารใหม่'), hasLength(2));
  });

  test(
    'AC25 rejects empty names, missing roots and third level before writing',
    () async {
      await expectLater(
        service.create(' '),
        failure(CategoryFailureCode.nameRequired),
      );
      await expectLater(
        service.rename(f.root, '\n'),
        failure(CategoryFailureCode.nameRequired),
      );
      for (final parent in [9999, f.child]) {
        await expectLater(
          service.create('bad', parentId: parent),
          failure(CategoryFailureCode.parentMustBeRoot),
        );
      }
      expect(await f.categories.getAll(), hasLength(3));
    },
  );

  test(
    'AC26 rename root and child preserves every financial field and paid state',
    () async {
      final template = await f.recurring.createTemplate(EntryKind.expense);
      final version = await f.recurring.saveVersion(
        f.version(templateId: template),
      );
      await f.expenses.save(
        f.expense(
          templateId: template,
          versionId: version,
          subcategoryId: f.child,
          actual: Money.parse('1720'),
          paidOn: LocalDate(2027, 2, 1),
          override: true,
        ),
      );
      Future<String> financial() async => jsonEncode({
        'versions':
            (await db
                    .customSelect('SELECT * FROM plan_versions ORDER BY id')
                    .get())
                .map((row) => row.data)
                .toList(),
        'expenses':
            (await db
                    .customSelect('SELECT * FROM expense_entries ORDER BY id')
                    .get())
                .map((row) => row.data)
                .toList(),
      });
      final before = await financial();
      await service.rename(f.root, 'อาหารใหม่');
      await service.rename(f.child, '  อาหารมื้อหลัก  ');
      expect(await financial(), before);
      expect((await f.categories.getAll())[1].name, 'อาหารมื้อหลัก');
      expect((await f.categories.getAll())[1].parentId, f.root);
    },
  );

  test('AC26 rejects deletion of roots with children and categories referenced only by templates', () async {
    await expectLater(service.delete(f.root), throwsA(isA<CategoryInUse>()));
    final template = await f.recurring.createTemplate(EntryKind.expense);
    await f.recurring.saveVersion(
      PlanVersion(
        templateId: template,
        kind: EntryKind.expense,
        fromMonth: YearMonth(2027, 1),
        name: 'บิล',
        amount: Money.zero,
        expenseKind: ExpenseKind.fixed,
        categoryId: f.otherRoot,
      ),
    );
    await expectLater(
      service.delete(f.otherRoot),
      throwsA(isA<CategoryInUse>()),
    );
    expect(await f.categories.getAll(), hasLength(3));
  });

  test('AC26 paid, cancelled and historical expenses protect direct and child categories', () async {
    final id = await f.expenses.save(
      f.expense(
        categoryId: f.otherRoot,
        actual: Money.zero,
        paidOn: LocalDate(2027, 2, 1),
      ),
    );
    await expectLater(
      service.delete(f.otherRoot),
      throwsA(isA<CategoryInUse>()),
    );
    expect((await f.expenses.getById(id))!.isPaid, isTrue);
    final template = await f.recurring.createTemplate(EntryKind.expense);
    final version = await f.recurring.saveVersion(
      f.version(templateId: template),
    );
    await f.expenses.save(
      f.expense(
        templateId: template,
        versionId: version,
        subcategoryId: f.child,
        cancelled: true,
      ),
    );
    await expectLater(service.delete(f.child), throwsA(isA<CategoryInUse>()));
    expect((await f.expenses.getForMonth(YearMonth(2027, 1))), hasLength(2));
  });

  test(
    'FR03 deletes only unused categories and missing IDs return typed failure',
    () async {
      final id = await service.create('ไม่ใช้แล้ว');
      await service.delete(id);
      expect((await f.categories.getAll()).any((row) => row.id == id), isFalse);
      await expectLater(
        service.delete(id),
        failure(CategoryFailureCode.notFound),
      );
      await expectLater(
        service.rename(id, 'ใหม่'),
        failure(CategoryFailureCode.notFound),
      );
    },
  );
}
