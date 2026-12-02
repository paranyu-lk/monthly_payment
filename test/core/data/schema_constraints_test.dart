import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/data/app_database.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../support/database_fixture.dart';

void main() {
  late AppDatabase db;
  late DatabaseFixture f;
  setUp(() async {
    db = memoryDatabase();
    f = DatabaseFixture(db);
    await f.seedCategories();
  });
  tearDown(() => db.close());
  final rejected = throwsA(isA<SqliteException>());
  test('WS-AC16 raw SQL rejects missing/fractional/negative counts and Regular count metadata', () async {
    for (final spec in [
      "'regular',1",
      "'installment',NULL",
      "'installment',-1",
      "'installment',1.5",
      "'bad',0",
    ]) {
      await expectLater(
        db.customStatement(
          "INSERT INTO expense_items(name,amount_satang,category_id,type,months_remaining) VALUES('x',100,${f.root},$spec)",
        ),
        rejected,
      );
    }
    await db.customStatement(
      "INSERT INTO expense_items(name,amount_satang,category_id,type,months_remaining) VALUES('Completed',9223372036854775807,${f.root},'installment',0)",
    );
    expect((await f.expenses.getAll()).single.isCompleted, isTrue);
    await expectLater(
      db.customStatement(
        "INSERT INTO expense_items(name,amount_satang,category_id,type,months_remaining) VALUES('Overflow',9223372036854775807,${f.root},'installment',2)",
      ),
      rejected,
    );
  });
  test('WS-AC17 raw SQL guards category depth/ownership, blank names, amounts and initialization singleton', () async {
    for (final sql in [
      "INSERT INTO categories(name,parent_id) VALUES('third',${f.child})",
      "INSERT INTO categories(name,parent_id) VALUES('bad',999)",
      "UPDATE categories SET parent_id=${f.otherRoot} WHERE id=${f.child}",
      "INSERT INTO income_items(name,amount_satang) VALUES(' ',0)",
      "INSERT INTO income_items(name,amount_satang) VALUES('x',-1)",
      "INSERT INTO income_items(name,amount_satang) VALUES('x',1.5)",
      "INSERT INTO expense_items(name,amount_satang,type,category_id) VALUES('x',0,'regular',${f.child})",
      "INSERT INTO expense_items(name,amount_satang,type,category_id,subcategory_id) VALUES('x',0,'regular',${f.otherRoot},${f.child})",
      "INSERT INTO worksheet_initialization(id) VALUES(2)",
    ]) {
      await expectLater(db.customStatement(sql), rejected);
    }
    await db.customStatement(
      "INSERT INTO expense_items(name,amount_satang,type,category_id,subcategory_id) VALUES('Valid',0,'regular',${f.root},${f.child})",
    );
    await expectLater(
      db.customStatement(
        "UPDATE expense_items SET category_id=${f.child},subcategory_id=NULL",
      ),
      rejected,
    );
    await expectLater(
      db.customStatement('DELETE FROM categories WHERE id=${f.root}'),
      rejected,
    );
    await expectLater(
      db.customStatement('DELETE FROM categories WHERE id=${f.child}'),
      rejected,
    );
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });
}
