import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/features/categories/application/category_service.dart';
import 'package:monthly_payment/features/categories/domain/category_rules.dart';

import '../../../support/database_fixture.dart';
import '../../../support/persistence_fixture.dart';

void main() {
  late AppDatabase db;
  late DatabaseFixture f;
  late CategoryService service;
  Matcher failure(CategoryFailureCode code) =>
      throwsA(isA<CategoryFailure>().having((e) => e.code, 'code', code));
  setUp(() async {
    db = memoryDatabase();
    f = DatabaseFixture(db);
    service = CategoryService(f.categories, f.work);
    await f.seedCategories();
  });
  tearDown(() => db.close());
  test(
    'WS-AC10 service creates both levels, duplicate names and Unicode safely',
    () async {
      final root = await service.create('  อาหารใหม่  ');
      final child = await service.create("อาหาร 'พิเศษ' 🍜", parentId: root);
      await service.create('อาหารใหม่');
      final rows = await f.categories.getAll();
      expect(rows.singleWhere((r) => r.id == root).name, 'อาหารใหม่');
      expect(rows.singleWhere((r) => r.id == child).parentId, root);
      expect(rows.where((r) => r.name == 'อาหารใหม่'), hasLength(2));
    },
  );
  test('WS-AC17 rejects blank names, nonexistent parents and third level before writing', () async {
    await expectLater(
      service.create(' '),
      failure(CategoryFailureCode.nameRequired),
    );
    await expectLater(
      service.rename(f.root, '\n'),
      failure(CategoryFailureCode.nameRequired),
    );
    await expectLater(f.categories.create(' '), throwsArgumentError);
    await expectLater(f.categories.rename(f.root, ' '), throwsArgumentError);
    for (final parent in [999, f.child]) {
      await expectLater(
        service.create('x', parentId: parent),
        failure(CategoryFailureCode.parentMustBeRoot),
      );
    }
    expect(await f.categories.getAll(), hasLength(3));
  });
  test('WS-AC10 category rename preserves every financial field including Completed', () async {
    await f.expenses.save(
      f.expense(
        subcategoryId: f.child,
        type: ExpenseType.installment,
        monthsRemaining: 0,
      ),
    );
    await f.income.save(f.incomeRecord());
    Future<Object?> financial() async => [
      for (final table in ['income_items', 'expense_items'])
        (await db.customSelect('SELECT * FROM $table').get())
            .map((r) => r.data)
            .toList(),
    ];
    final before = await financial();
    await service.rename(f.root, 'New root');
    await service.rename(f.child, 'New child');
    expect(await financial(), before);
    expect((await f.categories.getAll())[1].parentId, f.root);
  });
  test(
    'WS-RG12 child and Completed references prevent deletion without cascade',
    () async {
      await expectLater(service.delete(f.root), throwsA(isA<CategoryInUse>()));
      final id = await f.expenses.save(
        f.expense(
          subcategoryId: f.child,
          type: ExpenseType.installment,
          monthsRemaining: 0,
        ),
      );
      await expectLater(service.delete(f.child), throwsA(isA<CategoryInUse>()));
      await expectLater(
        f.categories.delete(f.root),
        throwsA(isA<CategoryInUse>()),
      );
      expect((await f.expenses.getById(id))!.isCompleted, isTrue);
      await f.expenses.delete(id);
      await service.delete(f.child);
      await service.delete(f.root);
      expect(await f.categories.getAll(), hasLength(1));
    },
  );
  test('WS-AC10 unused delete succeeds, missing IDs fail honestly and multi-write rollback preserves data', () async {
    final id = await service.create('Unused');
    await service.delete(id);
    await expectLater(
      service.delete(id),
      failure(CategoryFailureCode.notFound),
    );
    await expectLater(
      service.rename(id, 'x'),
      failure(CategoryFailureCode.notFound),
    );
    await expectLater(f.categories.delete(id), throwsStateError);
    await expectLater(f.categories.rename(id, 'x'), throwsStateError);
    final before = await snapshot(db);
    await expectLater(
      f.work.run(() async {
        await service.create('Rollback');
        throw StateError('Injected');
      }),
      throwsStateError,
    );
    expect(await snapshot(db), before);
  });
}
