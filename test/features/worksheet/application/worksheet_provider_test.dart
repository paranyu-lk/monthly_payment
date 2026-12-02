import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/features/worksheet/application/worksheet_providers.dart';

import '../../../support/database_fixture.dart';
import '../../../support/controlled_income_repository.dart';

void main() {
  test('WS-RG08 snapshot stream stays internally consistent across atomic item/category writes and rollback', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final f = DatabaseFixture(db);
    await f.seedCategories();
    final c = ProviderContainer.test(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    final events = <Object>[];
    final ready = Completer<void>();
    final done = Completer<void>();
    final listener = c.listen(worksheetProvider, (old, next) {
      if (next.hasValue) {
        final data = next.requireValue;
        events.add(data);
        expect(
          data.summary.income,
          data.income.fold(Money.zero, (sum, r) => sum + r.amount),
        );
        expect(
          data.summary.expenses,
          data.expenses.fold(Money.zero, (sum, r) => sum + r.contribution),
        );
        if (!ready.isCompleted) ready.complete();
        if (data.income.length == 2 && !done.isCompleted) done.complete();
      }
    }, fireImmediately: true);
    addTearDown(listener.close);
    await ready.future;
    await f.work.run(() async {
      await f.income.save(f.incomeRecord());
      await f.income.save(f.incomeRecord());
      await f.expenses.save(f.expense());
      await f.categories.rename(f.root, 'Renamed');
    });
    await done.future;
    final snapshot = await c.read(worksheetProvider.future);
    expect(snapshot.income, hasLength(2));
    expect(snapshot.expenses, hasLength(1));
    expect(snapshot.categories.first.name, 'Renamed');
    expect(() => snapshot.income.clear(), throwsUnsupportedError);
    expect(() => snapshot.expenses.clear(), throwsUnsupportedError);
    expect(() => snapshot.categories.clear(), throwsUnsupportedError);
    final before = events.length;
    await expectLater(
      f.work.run(() async {
        await f.income.save(f.incomeRecord());
        throw StateError('Injected');
      }),
      throwsStateError,
    );
    expect((await c.read(worksheetProvider.future)).income, hasLength(2));
    expect(events.length, before);
  });
  test('WS-AC20 initial snapshot failure surfaces until manual retry without writing data', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final f = DatabaseFixture(db);
    final income = ControlledIncomeRepository(f.income)..failReads = true;
    final c = ProviderContainer.test(
      overrides: [
        databaseProvider.overrideWithValue(db),
        incomeRepositoryProvider.overrideWithValue(income),
      ],
    );
    final listener = c.listen(worksheetProvider, (_, _) {});
    addTearDown(listener.close);
    await expectLater(c.read(worksheetProvider.future), throwsStateError);
    income.failReads = false;
    c.invalidate(worksheetProvider);
    expect((await c.read(worksheetProvider.future)).income, isEmpty);
    expect(income.saves, 0);
  });
}
