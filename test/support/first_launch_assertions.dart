import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> expectEmptyJanuary2027(WidgetTester tester) async {
  expect(find.text('แผนรายเดือน'), findsOneWidget);
  expect(find.text('มกราคม 2027'), findsOneWidget);
  expect(
    Localizations.localeOf(tester.element(find.byType(Scaffold))),
    const Locale('th', 'TH'),
  );
  for (final label in [
    'รายรับรวม',
    'ภาระรวม',
    'จ่ายแล้ว',
    'ยังต้องจ่าย',
    'เงินเหลือตามแผน',
  ]) {
    await tester.scrollUntilVisible(find.text(label), 120);
    final card = find.ancestor(
      of: find.text(label),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: card, matching: find.text('0.00 บาท')),
      findsOneWidget,
    );
  }
  await tester.scrollUntilVisible(find.text('ยังไม่มีภาระในเดือนนี้'), 120);
  expect(find.text('ยังไม่มีภาระในเดือนนี้'), findsOneWidget);
  expect(
    find.text('เริ่มวางแผนด้วยรายรับ หมวดหมู่ และภาระจ่ายของคุณ'),
    findsOneWidget,
  );
  expect(find.text('ค่าเช่า'), findsNothing);
  expect(find.text('Flutter Demo'), findsNothing);
  expect(tester.takeException(), isNull);
}
