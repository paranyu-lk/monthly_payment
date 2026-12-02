import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> expectEmptyJanuary2027(WidgetTester tester) async {
  expect(find.text('Monthly Payment'), findsOneWidget);
  expect(find.text('January 2027'), findsOneWidget);
  expect(
    Localizations.localeOf(tester.element(find.byType(Scaffold))),
    const Locale('en', 'US'),
  );
  for (final label in [
    'Income',
    'Total obligations',
    'Paid',
    'Unpaid',
    'Planned balance',
  ]) {
    await tester.scrollUntilVisible(find.text(label), 120);
    final card = find.ancestor(
      of: find.text(label),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: card, matching: find.text('THB 0.00')),
      findsOneWidget,
    );
  }
  await tester.scrollUntilVisible(find.text('No obligations this month.'), 120);
  expect(find.text('No obligations this month.'), findsOneWidget);
  expect(
    find.text('Start with your income, categories, and obligations.'),
    findsOneWidget,
  );
  expect(find.text('ค่าเช่า'), findsNothing);
  expect(find.text('Flutter Demo'), findsNothing);
  expect(tester.takeException(), isNull);
}
