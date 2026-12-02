import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../../support/database_fixture.dart';

final class TestDirectories extends PathProviderPlatform {
  TestDirectories(this.directory);
  final Directory directory;
  @override
  Future<String?> getTemporaryPath() async => Directory.systemTemp.path;
  @override
  Future<String?> getApplicationSupportPath() async => directory.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('WS-RG14 default provider shares worksheet store and disposes its connection', () async {
    final directory = Directory.systemTemp.createTempSync(
      'worksheet_provider_',
    );
    final original = PathProviderPlatform.instance;
    PathProviderPlatform.instance = TestDirectories(directory);
    final c = ProviderContainer();
    final db = c.read(databaseProvider);
    try {
      final f = DatabaseFixture(db);
      await f.seedCategories();
      final service = c.read(worksheetServiceProvider);
      expect(identical(service, c.read(worksheetServiceProvider)), isTrue);
      await service.saveIncome(f.incomeRecord());
      await service.saveExpense(f.expense());
      expect((await service.summary()).income, Money.parse('30000.10'));
      expect(await c.read(categoryRepositoryProvider).getAll(), hasLength(3));
      expect(await c.read(expenseRepositoryProvider).getAll(), hasLength(1));
      expect(await c.read(incomeRepositoryProvider).getAll(), hasLength(1));
      expect(
        File('${directory.path}/worksheet_calculator.sqlite').existsSync(),
        isTrue,
      );
      expect(
        File('${directory.path}/monthly_payment.sqlite').existsSync(),
        isFalse,
      );
      await service.deleteIncome((await f.income.getAll()).single.id!);
      await service.deleteExpense((await f.expenses.getAll()).single.id!);
    } finally {
      c.dispose();
      await db.close();
      PathProviderPlatform.instance = original;
      await directory.delete(recursive: true);
    }
  });
  test('WS-RG14 overrides isolate separate worksheet containers', () async {
    final warn = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
      () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = warn,
    );
    final a = memoryDatabase();
    final b = memoryDatabase();
    addTearDown(a.close);
    addTearDown(b.close);
    final ca = ProviderContainer.test(
      overrides: [databaseProvider.overrideWithValue(a)],
    );
    final cb = ProviderContainer.test(
      overrides: [databaseProvider.overrideWithValue(b)],
    );
    await ca.read(categoryRepositoryProvider).create('Only A');
    expect(await cb.read(categoryRepositoryProvider).getAll(), isEmpty);
  });
}
