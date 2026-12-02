import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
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

  test('RG18 default providers share app-support database and dispose their connection', () async {
    final directory = Directory.systemTemp.createTempSync(
      'monthly_payment_provider_',
    );
    final original = PathProviderPlatform.instance;
    PathProviderPlatform.instance = TestDirectories(directory);
    final container = ProviderContainer();
    final db = container.read(databaseProvider);
    try {
      final category = container.read(categoryRepositoryProvider);
      final recurring = container.read(recurringRepositoryProvider);
      final expenses = container.read(expenseRepositoryProvider);
      final income = container.read(incomeRepositoryProvider);
      final work = container.read(unitOfWorkProvider);
      final fixture = DatabaseFixture(db);
      await work.run(() async {
        await category.create('ข้อมูลทดสอบ');
        await recurring.createTemplate(EntryKind.income);
      });
      expect(await fixture.categories.getAll(), hasLength(1));
      expect(await fixture.recurring.getTemplates(), hasLength(1));
      expect(await expenses.getForMonth(YearMonth(2027, 1)), isEmpty);
      expect(await income.getForMonth(YearMonth(2027, 1)), isEmpty);
      expect(
        File('${directory.path}/monthly_payment.sqlite').existsSync(),
        isTrue,
      );
    } finally {
      container.dispose();
      await db.close();
      PathProviderPlatform.instance = original;
      directory.deleteSync(recursive: true);
    }
  });

  test(
    'RG18 database provider overrides keep independent containers isolated',
    () async {
      final warn = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      addTearDown(
        () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = warn,
      );
      final first = memoryDatabase();
      final second = memoryDatabase();
      final a = ProviderContainer.test(
        overrides: [databaseProvider.overrideWithValue(first)],
      );
      final b = ProviderContainer.test(
        overrides: [databaseProvider.overrideWithValue(second)],
      );
      addTearDown(first.close);
      addTearDown(second.close);
      await a.read(categoryRepositoryProvider).create('เฉพาะ A');
      expect(await a.read(categoryRepositoryProvider).getAll(), hasLength(1));
      expect(await b.read(categoryRepositoryProvider).getAll(), isEmpty);
    },
  );
}
