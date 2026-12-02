import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/core/domain/local_date.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:monthly_payment/features/recurring/domain/scoped_change.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/database_fixture.dart';
import '../test/support/persistence_fixture.dart';
import '../test/support/recurrence_fixture.dart';
import '../test/support/scoped_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final kind in EntryKind.values) {
    testWidgets(
      'AC12 / AC13 / AC14 / RG01 / RG05 ${kind.name} native scoped edits preserve overrides and cancellations after restart',
      (tester) async {
        final directory = await (await getTemporaryDirectory()).createTemp(
          'monthly_payment_scoped_native_',
        );
        addTearDown(() async {
          if (await directory.exists()) await directory.delete(recursive: true);
        });
        AppDatabase open() =>
            AppDatabase.open(directory: () async => directory);
        final first = open();
        late String before;
        try {
          final f = DatabaseFixture(first);
          final s = await ScopedFixture.seed(f, kind: kind);
          final april = YearMonth(2027, 4);
          final june = YearMonth(2027, 6);
          final december = YearMonth(2027, 12);
          await s.service.apply(
            await s.service.preview(
              RecurringChange.revise(
                templateId: s.templateId,
                month: june,
                revision: s.revision(june, amount: '9000'),
              ),
              through: december,
            ),
          );
          await s.service.apply(
            await s.service.preview(
              RecurringChange.month(
                templateId: s.templateId,
                month: YearMonth(2027, 3),
                edit: s.edit(
                  amount: '1700',
                  actual: kind == EntryKind.expense ? Money.zero : null,
                ),
              ),
              through: december,
            ),
          );
          await s.service.apply(
            await s.service.preview(
              RecurringChange.cancel(
                templateId: s.templateId,
                month: YearMonth(2027, 7),
              ),
              through: december,
            ),
          );
          final preview = await s.service.preview(
            RecurringChange.revise(
              templateId: s.templateId,
              month: april,
              revision: s.revision(april),
            ),
            through: december,
          );
          final unchanged = await snapshot(first);
          expect(preview.impact.change.month, april);
          expect(await snapshot(first), unchanged);
          await s.service.apply(preview);
          if (kind == EntryKind.expense) {
            expect((await s.expense(3)).actual, Money.zero);
            expect((await s.expense(4)).planned, Money.parse('8500'));
            expect((await s.expense(6)).planned, Money.parse('8500'));
            expect((await s.expense(7)).isCancelled, isTrue);
          } else {
            expect((await s.income(3)).amount, Money.parse('1700'));
            expect((await s.income(4)).amount, Money.parse('8500'));
            expect((await s.income(6)).amount, Money.parse('8500'));
            expect((await s.income(7)).isCancelled, isTrue);
          }
          expect(
            (await f.recurring.getVersions(s.templateId))
                .where((v) => v.isSuperseded),
            hasLength(1),
          );
          final stopped = await s.service.preview(
            RecurringChange.stop(
              templateId: s.templateId,
              month: YearMonth(2027, 8),
            ),
            through: december,
          );
          expect(
            stopped.impact.expenseRemovals.length +
                stopped.impact.incomeRemovals.length,
            5,
          );
          await s.service.apply(stopped);
          before = await snapshot(first);
        } finally {
          await first.close();
        }
        final reopened = open();
        try {
          final f = DatabaseFixture(reopened);
          await generationService(f).ensureThrough(YearMonth(2028, 1));
          expect(await snapshot(reopened), before);
          expect(await f.expenses.getForMonth(YearMonth(2027, 8)), isEmpty);
          expect(await f.income.getForMonth(YearMonth(2027, 8)), isEmpty);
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

  testWidgets(
    'RG22 native stop retains unmaterialized overdue months and previews future removals',
    (tester) async {
      final directory = await (await getTemporaryDirectory()).createTemp(
        'monthly_payment_scoped_arrears_',
      );
      addTearDown(() async {
        if (await directory.exists()) await directory.delete(recursive: true);
      });
      final db = AppDatabase.open(directory: () async => directory);
      try {
        final f = DatabaseFixture(db);
        final s = await ScopedFixture.seed(f, through: YearMonth(2027, 1));
        s.clock.date = LocalDate(2027, 8, 15);
        final preview = await s.service.preview(
          RecurringChange.stop(
            templateId: s.templateId,
            month: YearMonth(2027, 4),
          ),
          through: YearMonth(2027, 12),
        );
        expect(
          preview.impact.retainedExpenses.where((r) => r.id == null),
          hasLength(4),
        );
        expect(preview.impact.expenseRemovals, hasLength(5));
        await s.service.apply(preview);
        await generationService(f).ensureThrough(YearMonth(2027, 12));
        expect(await f.expenses.getForTemplate(s.templateId), hasLength(7));
        expect((await s.expense(7)).planned, Money.parse('1500'));
      } finally {
        await db.close();
      }
    },
  );
}
