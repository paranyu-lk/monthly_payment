import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/database_fixture.dart';
import '../test/support/legacy_fixture.dart';
import '../test/support/persistence_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'WS-AC18 / WS-AC21 native worksheet imports categories only and preserves legacy through reopen',
    (tester) async {
      final directory = await (await getTemporaryDirectory()).createTemp(
        'worksheet_native_',
      );
      addTearDown(() async {
        if (await directory.exists()) await directory.delete(recursive: true);
      });
      await createLegacyFixture(directory);
      final legacyBefore = await legacySnapshot(directory);
      AppDatabase open() => AppDatabase.open(directory: () async => directory);
      final db = open();
      late String before;
      try {
        final f = DatabaseFixture(db);
        expect(await f.categories.getAll(), hasLength(3));
        expect(await f.income.getAll(), isEmpty);
        expect(await f.expenses.getAll(), isEmpty);
        await f.categories.delete(
          30,
        ); // Legacy-only payment/template refs do not apply.
        await populatePersistenceFixture(f);
        final totals = await worksheetService(f).summary();
        expect(totals.income, Money.parse('32000'));
        expect(totals.expenses, Money.parse('16000'));
        expect(totals.balance, Money.parse('16000'));
        before = await snapshot(db);
        await expectLater(
          f.work.run(() async {
            await f.income.save(f.incomeRecord());
            throw StateError('Injected failure');
          }),
          throwsStateError,
        );
        expect(await snapshot(db), before);
      } finally {
        await db.close();
      }
      expect(await legacySnapshot(directory), legacyBefore);
      final reopened = open();
      try {
        await reopened.ready();
        expect(await snapshot(reopened), before);
        final f = DatabaseFixture(reopened);
        expect(
          (await f.expenses.getAll())
              .singleWhere((r) => r.name == 'Phone')
              .monthsRemaining,
          6,
        );
        expect((await f.expenses.getAll()).last.isCompleted, isTrue);
        expect(
          await reopened.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
      } finally {
        await reopened.close();
      }
      expect(await legacySnapshot(directory), legacyBefore);
    },
  );
}
