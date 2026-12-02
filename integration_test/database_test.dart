import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:monthly_payment/core/domain/money.dart';
import 'package:monthly_payment/core/domain/year_month.dart';
import 'package:path_provider/path_provider.dart';

import '../test/support/database_fixture.dart';
import '../test/support/persistence_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'AC24 / AC27 native SQLite closes/reopens and rolls back failed writes',
    (tester) async {
      final directory = await (await getTemporaryDirectory()).createTemp(
        'monthly_payment_db_test_',
      );
      AppDatabase open() => AppDatabase.open(directory: () async => directory);
      final first = open();
      late String before;
      try {
        final f = DatabaseFixture(first);
        await f.work.run(() => populatePersistenceFixture(f));
        before = await snapshot(first);
      } finally {
        await first.close();
      }
      final reopened = open();
      try {
        final f = DatabaseFixture(reopened);
        expect(await snapshot(reopened), before);
        expect(
          (await f.expenses.getForMonth(YearMonth(2027, 2))).single.isCancelled,
          isTrue,
        );
        expect(
          (await f.expenses.getForMonth(YearMonth(2027, 1))).first.actual,
          Money.parse('1720'),
        );
        await expectLater(
          f.work.run(() async {
            await f.categories.create('ต้อง rollback');
            throw StateError('Injected failure');
          }),
          throwsStateError,
        );
        expect(await snapshot(reopened), before);
        expect(
          await reopened.customSelect('PRAGMA foreign_key_check').get(),
          isEmpty,
        );
        expect(
          File('${directory.path}/monthly_payment.sqlite').existsSync(),
          isTrue,
        );
      } finally {
        await reopened.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
