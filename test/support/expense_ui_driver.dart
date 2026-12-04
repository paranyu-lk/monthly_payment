import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shared real interactions for widget and native worksheet flows.
final class ExpenseUiDriver {
  ExpenseUiDriver(this.tester);
  final WidgetTester tester;
  Finder get worksheetScroll => find
      .descendant(
        of: find.byKey(const ValueKey('worksheet-scroll')),
        matching: find.byType(Scrollable),
      )
      .first;
  Finder get formScroll => find
      .descendant(
        of: find.byKey(const ValueKey('expense-form-scroll')),
        matching: find.byType(Scrollable),
      )
      .first;

  Future<void> waitFor(Finder target) async {
    for (var frame = 0; frame < 600 && target.evaluate().isEmpty; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(target, findsWidgets);
  }

  Future<void> add() async {
    await waitFor(find.byKey(const ValueKey('worksheet-scroll')));
    // Expanded groups can leave the Add action outside the lazy list's mounted
    // range. Return to its known leading item before scrolling down to Add.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('summary-income')),
      -240,
      scrollable: worksheetScroll,
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Add expense'),
      180,
      scrollable: worksheetScroll,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();
  }

  Future<void> enter(String key, String text) async {
    final field = find.byKey(ValueKey(key));
    await tester.ensureVisible(field);
    await tester.enterText(field, text);
    await tester.pump();
  }

  Future<void> choose(String key, String text) async {
    final field = find.byKey(ValueKey(key));
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> fields({
    required String name,
    required String amount,
    required String root,
    String? child,
    String? months,
    String notes = '',
  }) async {
    await enter('expense-name', name);
    if (months != null) await choose('expense-type', 'Installment');
    await enter('expense-amount', amount);
    if (months != null) await enter('expense-months', months);
    await choose('category-root', root);
    if (child != null) await choose('category-child', child);
    await enter('expense-notes', notes);
  }

  Future<void> tapSave({String formKey = 'expense-form-scroll'}) async {
    await tester.scrollUntilVisible(
      find.text('Save'),
      180,
      scrollable: find
          .descendant(
            of: find.byKey(ValueKey(formKey)),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(
      find.byType(SnackBar),
      findsNothing,
      reason: 'A prior message must not cover form actions.',
    );
    final save = find.widgetWithText(FilledButton, 'Save');
    // Native IME insets can arrive after Flutter animations settle. Reveal the
    // target again after layout, until its actual hit test reaches the button.
    for (var frame = 0; frame < 600; frame++) {
      await tester.ensureVisible(save);
      await tester.pump(const Duration(milliseconds: 16));
      if (save.hitTestable().evaluate().isNotEmpty) break;
    }
    expect(save.hitTestable(), findsOneWidget);
    await tester.tap(save);
  }

  Future<void> submit() async {
    await tapSave();
    await tester.pumpAndSettle();
  }

  Future<void> save() async {
    await submit();
    await waitFor(find.byKey(const ValueKey('worksheet-scroll')));
    await tester.pumpAndSettle();
  }

  Future<void> total(String key, String amount) async {
    final card = find.byKey(ValueKey('summary-$key'));
    await tester.scrollUntilVisible(card, -180, scrollable: worksheetScroll);
    await waitFor(
      find.descendant(of: card, matching: find.text('THB $amount')),
    );
  }

  Future<void> expand(int root, {int? child}) async {
    Future<void> expandTile(Finder tile) async {
      final header = find
          .descendant(of: tile, matching: find.byType(ListTile))
          .first;
      await tester.scrollUntilVisible(header, 180, scrollable: worksheetScroll);
      await tester.pumpAndSettle();
      if (!ExpansibleController.of(tester.element(header)).isExpanded) {
        await tester.tap(header);
        await tester.pumpAndSettle();
      }
    }

    final rootCard = find.byKey(ValueKey('expense-category-$root'));
    await tester.scrollUntilVisible(rootCard, 180, scrollable: worksheetScroll);
    await expandTile(find.byKey(PageStorageKey('expense-root-tile-$root')));
    if (child != null) {
      await expandTile(
        find.byKey(PageStorageKey('expense-subcategory-$child')),
      );
    }
  }

  Future<void> action(int id, int root, String action, {int? child}) async {
    await expand(root, child: child);
    final menu = find.byKey(ValueKey('expense-menu-$id'));
    await tester.scrollUntilVisible(menu, 180, scrollable: worksheetScroll);
    await tester.pumpAndSettle();
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  Future<void> groupTotal(int id, String amount, {bool child = false}) async {
    final text = find.byKey(ValueKey('${child ? 'child' : 'main'}-total-$id'));
    await tester.scrollUntilVisible(text, 180, scrollable: worksheetScroll);
    await waitFor(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            w.key == ValueKey('${child ? 'child' : 'main'}-total-$id') &&
            w.data == 'THB $amount',
      ),
    );
  }
}
