import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/data/database_providers.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:monthly_payment/features/recurring/application/recurring_providers.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/database_fixture.dart';
import '../test/support/persistence_fixture.dart';
import '../test/support/recurrence_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'AC10 / AC11 / AC15 / RG01 / RG04 native generation backfills, reopens and retains paid/cancelled months',
    (tester) async {
      final directory = await (await getTemporaryDirectory()).createTemp(
        'monthly_payment_recurring_',
      );
      addTearDown(() async {
        if (await directory.exists()) await directory.delete(recursive: true);
      });
      AppDatabase open() => AppDatabase.open(directory: () async => directory);
      final first = open();
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(first)],
      );
      late String before;
      late int paidId;
      late int cancelledId;
      try {
        final f = DatabaseFixture(first);
        await seedRecurrenceFixture(f);
        final service = container.read(planGenerationServiceProvider);
        final results = await Future.wait([
          service.ensureThrough(YearMonth(2028, 1)),
          service.ensureThrough(YearMonth(2028, 1)),
        ]);
        expect(results.fold(0, (sum, r) => sum + r.expensesCreated), 32);
        expect(results.fold(0, (sum, r) => sum + r.incomeCreated), 13);
        await expectRecurrenceFixture(f);
        final rent = (await f.expenses.getForMonth(YearMonth(2027, 1)))
            .singleWhere((e) => e.name == 'Rent');
        paidId = rent.id!;
        await f.expenses.save(
          f.expense(
            id: paidId,
            templateId: rent.sourceTemplateId,
            versionId: rent.sourceVersionId,
            month: rent.month,
            kind: ExpenseKind.fixed,
            actual: Money.zero,
            paidOn: LocalDate(2027, 2, 1),
            override: true,
          ),
        );
        final variable = (await f.expenses.getForMonth(YearMonth(2027, 3)))
            .singleWhere((e) => e.name == 'Electricity');
        cancelledId = variable.id!;
        await f.expenses.save(
          f.expense(
            id: cancelledId,
            templateId: variable.sourceTemplateId,
            versionId: variable.sourceVersionId,
            month: variable.month,
            cancelled: true,
          ),
        );
        before = await snapshot(first);
      } finally {
        container.dispose();
        await first.close();
      }
      final reopened = open();
      try {
        final f = DatabaseFixture(reopened);
        final result = await generationService(f)
            .ensureThrough(YearMonth(2028, 1));
        expect(result.expensesCreated, 0);
        expect(result.incomeCreated, 0);
        expect(await snapshot(reopened), before);
        final paid = (await f.expenses.getById(paidId))!;
        expect(paid.actual, Money.zero);
        expect(paid.paidOn, LocalDate(2027, 2, 1));
        expect(paid.month, YearMonth(2027, 1));
        expect((await f.expenses.getById(cancelledId))!.isCancelled, isTrue);
        final extended = await generationService(f)
            .ensureThrough(YearMonth(2028, 2));
        expect(extended.expensesCreated, 2);
        expect(extended.incomeCreated, 1);
        expect(
          (await f.expenses.getForMonth(YearMonth(2028, 2)))
              .any((e) => e.kind == ExpenseKind.installment),
          isFalse,
        );
        expect(
          await reopened.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
      } finally {
        await reopened.close();
      }
    },
  );
}
