import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/money.dart';

import '../../support/database_fixture.dart';
import '../../support/persistence_fixture.dart';

void main() {
  late AppDatabase db;
  late DatabaseFixture f;
  setUp(() {
    db = memoryDatabase();
    f = DatabaseFixture(db);
  });
  tearDown(() => db.close());
  test('WS-AC08 real SQLite fixture matches independent summary and stored notes/types', () async {
    await populatePersistenceFixture(f);
    final result = await worksheetService(f).summary();
    expect(result.income, Money.parse('32000'));
    expect(result.expenses, Money.parse('16000'));
    expect(result.balance, Money.parse('16000'));
    expect(result.mainTotals[f.root], Money.parse('6000'));
    final rows = await f.expenses.getAll();
    expect(rows, hasLength(5));
    expect(rows.singleWhere((r) => r.name == 'Phone').notes, 'โทรศัพท์');
    expect(rows.last.isCompleted, isTrue);
    expect(rows.last.remainingAmount, Money.zero);
  });
  test('WS-AC02 / WS-AC03 item CRUD preserves identity, optional fields and fails missing IDs', () async {
    await f.seedCategories();
    final service = worksheetService(f);
    final income = await service.saveIncome(f.incomeRecord());
    await service.saveIncome(
      IncomeItem(
        id: income,
        name: ' Renamed ',
        amount: Money.zero,
        notes: 'Changed',
      ),
    );
    expect((await f.income.getById(income))!.name, 'Renamed');
    expect((await f.income.getById(income))!.amount, Money.zero);
    expect((await f.income.getById(income))!.notes, 'Changed');
    final expense = await service.saveExpense(
      f.expense(subcategoryId: f.child),
    );
    await service.saveExpense(
      ExpenseItem(
        id: expense,
        name: 'Phone',
        amount: Money.parse('2000'),
        type: ExpenseType.installment,
        categoryId: f.otherRoot,
        monthsRemaining: 0,
      ),
    );
    var row = (await f.expenses.getById(expense))!;
    expect(row.isCompleted, isTrue);
    expect(row.subcategoryId, isNull);
    expect(row.notes, '');
    await service.saveExpense(
      ExpenseItem(
        id: expense,
        name: 'Phone',
        amount: Money.parse('2000'),
        type: ExpenseType.installment,
        categoryId: f.otherRoot,
        monthsRemaining: 3,
      ),
    );
    expect((await service.summary()).expenses, Money.parse('2000'));
    await service.saveExpense(
      ExpenseItem(
        id: expense,
        name: 'Regular',
        amount: Money.parse('2000'),
        type: ExpenseType.regular,
        categoryId: f.root,
      ),
    );
    row = (await f.expenses.getById(expense))!;
    expect(row.type, ExpenseType.regular);
    expect(row.monthsRemaining, isNull);
    expect(row.remainingAmount, isNull);
    expect(await f.expenses.getById(999), isNull);
    expect(await f.income.getById(999), isNull);
    await expectLater(
      service.saveIncome(f.incomeRecord(id: 999)),
      throwsStateError,
    );
    await expectLater(
      service.saveExpense(f.expense(id: 999)),
      throwsStateError,
    );
    await service.deleteExpense(expense);
    await service.deleteIncome(income);
    expect(await f.expenses.getAll(), isEmpty);
    expect(await f.income.getAll(), isEmpty);
    await expectLater(service.deleteExpense(expense), throwsStateError);
    await expectLater(service.deleteIncome(income), throwsStateError);
  });
  test('WS-AC15 / WS-RG06 valid individual amounts cannot overflow aggregates on insert/update', () async {
    await f.seedCategories();
    final max = Money.parse('92233720368547758.07');
    final id = await f.income.save(f.incomeRecord(amount: max));
    final before = await snapshot(db);
    await expectLater(
      f.income.save(f.incomeRecord(amount: Money.parse('0.01'))),
      throwsRangeError,
    );
    expect(await snapshot(db), before);
    await f.income.save(f.incomeRecord(id: id, amount: Money.zero));
    final expense = await f.expenses.save(f.expense(amount: max));
    final full = await snapshot(db);
    await expectLater(
      f.expenses.save(f.expense(amount: Money.parse('0.01'))),
      throwsRangeError,
    );
    expect(await snapshot(db), full);
    await f.expenses.save(f.expense(id: expense, amount: Money.zero));
    final small = await f.expenses.save(f.expense(amount: Money.parse('0.01')));
    final base = await snapshot(db);
    await expectLater(
      f.expenses.save(f.expense(id: expense, amount: max)),
      throwsRangeError,
    );
    expect(await snapshot(db), base);
    expect((await f.expenses.getById(small))!.amount, Money.parse('0.01'));
  });
  test('WS-AC20 batch failure rolls back all writes; retry does not duplicate them', () async {
    await f.seedCategories();
    final before = await snapshot(db);
    await expectLater(
      f.work.run(() async {
        await f.income.save(f.incomeRecord());
        await f.expenses.save(f.expense());
        throw StateError('Injected failure');
      }),
      throwsStateError,
    );
    expect(await snapshot(db), before);
    await f.work.run(() async {
      await f.income.save(f.incomeRecord());
      await f.expenses.save(f.expense());
    });
    expect(await f.income.getAll(), hasLength(1));
    expect(await f.expenses.getAll(), hasLength(1));
  });
  test('WS-RG08 real streams expose initial values and committed atomic batch only', () async {
    await f.seedCategories();
    final incomeEvents = <List<IncomeItem>>[];
    final expenseEvents = <List<ExpenseItem>>[];
    final categoryEvents = <List<CategoryRecord>>[];
    final incomeReady = Completer<void>();
    final expenseReady = Completer<void>();
    final categoryReady = Completer<void>();
    final incomeDone = Completer<void>();
    final expenseDone = Completer<void>();
    final categoryDone = Completer<void>();
    final a = f.income.watchAll().listen((r) {
      incomeEvents.add(r);
      if (!incomeReady.isCompleted) incomeReady.complete();
      if (r.length == 2 && !incomeDone.isCompleted) incomeDone.complete();
    });
    final b = f.expenses.watchAll().listen((r) {
      expenseEvents.add(r);
      if (!expenseReady.isCompleted) expenseReady.complete();
      if (r.length == 2 && !expenseDone.isCompleted) expenseDone.complete();
    });
    final c = f.categories.watchAll().listen((r) {
      categoryEvents.add(r);
      if (!categoryReady.isCompleted) categoryReady.complete();
      if (r.length == 4 && !categoryDone.isCompleted) categoryDone.complete();
    });
    addTearDown(a.cancel);
    addTearDown(b.cancel);
    addTearDown(c.cancel);
    await Future.wait([
      incomeReady.future,
      expenseReady.future,
      categoryReady.future,
    ]);
    await f.work.run(() async {
      await f.income.save(f.incomeRecord());
      await f.income.save(f.incomeRecord());
      await f.expenses.save(f.expense());
      await f.expenses.save(f.expense());
      await f.categories.create('More');
    });
    await Future.wait([
      incomeDone.future,
      expenseDone.future,
      categoryDone.future,
    ]);
    expect(incomeEvents.map((r) => r.length), [0, 2]);
    expect(expenseEvents.map((r) => r.length), [0, 2]);
    expect(categoryEvents.map((r) => r.length), [3, 4]);
  });
}
