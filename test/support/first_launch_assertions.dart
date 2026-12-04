import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> expectEmptyWorksheet(WidgetTester tester) async {
  expect(find.text('Monthly Payment'), findsOneWidget);
  expect(
    Localizations.localeOf(tester.element(find.byType(Scaffold))),
    const Locale('en', 'US'),
  );
  for (final key in ['income', 'expenses', 'balance']) {
    final card = find.byKey(ValueKey('summary-$key'));
    await tester.scrollUntilVisible(card, 120);
    expect(
      find.descendant(of: card, matching: find.text('THB 0.00')),
      findsOneWidget,
    );
  }
  await tester.scrollUntilVisible(find.text('Add income'), 120);
  expect(find.text('No income yet. Add your first income.'), findsOneWidget);
  await tester.scrollUntilVisible(find.text('Add expense'), 120);
  expect(find.text('Add expense'), findsOneWidget);
  await tester.scrollUntilVisible(find.text('No expenses yet.'), 120);
  expect(find.byType(DatePickerDialog), findsNothing);
  for (final obsolete in [
    'Paid',
    'Unpaid',
    'Planned balance',
    'Total obligations',
    'January 2027',
    'Flutter Demo',
  ]) {
    expect(find.text(obsolete), findsNothing);
  }
  expect(tester.takeException(), isNull);
}
