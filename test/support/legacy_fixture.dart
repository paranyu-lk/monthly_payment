import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';

import '../drift/legacy/schema_v1.dart';

Future<void> createLegacyFixture(
  Directory directory, {
  bool empty = false,
}) async {
  final db = DatabaseAtV1(
    NativeDatabase(File('${directory.path}/monthly_payment.sqlite')),
  );
  try {
    await db.customStatement('PRAGMA foreign_keys=ON');
    if (!empty) {
      // Deliberately put a child's ID before its root to exercise import order.
      await db.customStatement(
        "INSERT INTO categories(id,name,parent_id) VALUES (20,'อาหาร',NULL),(10,'มื้อหลัก 🍜',20),(30,'Legacy-only',NULL)",
      );
      await db.customStatement(
        "INSERT INTO plan_templates(id,kind) VALUES(1,'expense')",
      );
      await db.customStatement(
        "INSERT INTO plan_versions(id,template_id,kind,from_month,name,amount_satang,expense_kind,category_id) VALUES(1,1,'expense','2027-01','Legacy bill',10000,'fixed',30)",
      );
      await db.customStatement(
        "INSERT INTO expense_entries(month,name,expense_kind,planned_satang,actual_satang,category_id,paid_on) VALUES('2027-01','Paid legacy','fixed',10000,10000,30,'2027-02-01')",
      );
      await db.customStatement(
        "INSERT INTO income_entries(month,name,amount_satang) VALUES('2027-01','Legacy salary',3000000)",
      );
    }
  } finally {
    await db.close();
  }
}

Future<String> legacySnapshot(Directory directory) async {
  final db = DatabaseAtV1(
    NativeDatabase(File('${directory.path}/monthly_payment.sqlite')),
  );
  try {
    final result = <String, Object?>{};
    for (final table in [
      'categories',
      'plan_templates',
      'plan_versions',
      'expense_entries',
      'income_entries',
    ]) {
      result[table] =
          (await db.customSelect('SELECT * FROM $table ORDER BY id').get())
              .map((r) => r.data)
              .toList();
    }
    result['version'] =
        (await db.customSelect('PRAGMA user_version').getSingle()).data;
    result['schema'] =
        (await db
                .customSelect(
                  "SELECT name,type,sql FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY name",
                )
                .get())
            .map((row) => row.data)
            .toList();
    return jsonEncode(result);
  } finally {
    await db.close();
  }
}
