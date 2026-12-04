import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/features/expenses/domain/expense_validation.dart';

import '../../../support/database_fixture.dart';
import '../../../support/persistence_fixture.dart';

void main() {
  test('WS-AC17 commit-time validation rejects stale roots and wrong/deleted children atomically', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final f = DatabaseFixture(db);
    await f.seedCategories();
    final service = worksheetService(f);
    final before = await snapshot(db);
    await expectLater(
      service.saveExpense(f.expense(categoryId: f.child)),
      throwsA(
        isA<ExpenseCategoryFailure>().having(
          (e) => e.field,
          'field',
          ExpenseCategoryField.main,
        ),
      ),
    );
    await expectLater(
      service.saveExpense(
        f.expense(categoryId: f.otherRoot, subcategoryId: f.child),
      ),
      throwsA(
        isA<ExpenseCategoryFailure>().having(
          (e) => e.field,
          'field',
          ExpenseCategoryField.child,
        ),
      ),
    );
    expect(await snapshot(db), before);
    await f.categories.delete(f.child);
    await expectLater(
      service.saveExpense(f.expense(subcategoryId: f.child)),
      throwsA(isA<ExpenseCategoryFailure>()),
    );
    await f.categories.delete(f.root);
    await expectLater(
      service.saveExpense(f.expense()),
      throwsA(isA<ExpenseCategoryFailure>()),
    );
    expect(await f.expenses.getAll(), isEmpty);
  });
  test('WS-AC11 / WS-RG06 service preserves identity/type changes and rolls back aggregate overflow', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final f = DatabaseFixture(db);
    await f.seedCategories();
    final service = worksheetService(f);
    final id = await service.saveExpense(
      f.expense(
        type: ExpenseType.installment,
        monthsRemaining: 0,
        amount: Money.parse('92233720368547758.07'),
      ),
    );
    await service.saveExpense(
      f.expense(id: id, amount: Money.parse('92233720368547758.07')),
    );
    final before = await snapshot(db);
    await expectLater(
      service.saveExpense(f.expense(amount: Money.parse('0.01'))),
      throwsRangeError,
    );
    expect(await snapshot(db), before);
    expect((await f.expenses.getById(id))!.monthsRemaining, isNull);
    await service.saveExpense(
      f.expense(id: id, type: ExpenseType.installment, monthsRemaining: 0),
    );
    expect((await service.summary()).expenses, Money.zero);
  });
}
