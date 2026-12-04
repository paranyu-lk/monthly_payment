import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/database_providers.dart';
import '../../../core/domain/financial_records.dart';
import '../../../core/domain/money.dart';
import '../../categories/presentation/category_management_page.dart';
import '../../expenses/domain/expense_validation.dart';
import '../../expenses/presentation/expense_form_page.dart';
import '../../expenses/presentation/expense_groups.dart';
import '../../income/domain/income_validation.dart';
import '../../income/presentation/income_form_page.dart';
import '../../worksheet/application/worksheet_providers.dart';
import '../../worksheet/domain/worksheet_snapshot.dart';

class MonthlySummaryPage extends ConsumerStatefulWidget {
  const MonthlySummaryPage({super.key});
  @override
  ConsumerState<MonthlySummaryPage> createState() => _MonthlySummaryPageState();
}

class _MonthlySummaryPageState extends ConsumerState<MonthlySummaryPage> {
  bool _confirming = false;
  bool _formOpen = false;
  String? _deleting;
  bool get _busy => _confirming || _deleting != null;
  void _message(String value) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _form([IncomeItem? item]) =>
      _openForm(IncomeFormPage(income: item), 'Income saved.');
  Future<void> _expenseForm([ExpenseItem? item]) =>
      _openForm(ExpenseFormPage(expense: item), 'Expense saved.');

  Future<void> _openForm(Widget form, String success) async {
    if (_busy || _formOpen) return;
    _formOpen = true;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.removeCurrentSnackBar();
    try {
      final saved = await Navigator.of(context)
          .push<bool>(MaterialPageRoute(builder: (_) => form));
      if (saved == true && mounted) _message(success);
    } finally {
      _formOpen = false;
    }
  }

  Future<void> _delete(IncomeItem item) => _deleteRecord(
    name: item.name,
    kind: 'income',
    remove: () => ref.read(worksheetServiceProvider).deleteIncome(item.id!),
    failureMessage: incomeFailureMessage,
  );
  Future<void> _deleteExpense(ExpenseItem item) => _deleteRecord(
    name: item.name,
    kind: 'expense',
    remove: () => ref.read(worksheetServiceProvider).deleteExpense(item.id!),
    failureMessage: expenseFailureMessage,
  );
  Future<void> _deleteRecord({
    required String name,
    required String kind,
    required Future<void> Function() remove,
    required String Function(Object, String) failureMessage,
  }) async {
    if (_busy) return;
    setState(() => _confirming = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('Delete “$name”?'),
        content: Text(
          'This $kind will be removed from your worksheet. Totals will update after deletion.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete $kind'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() {
      _confirming = false;
      if (confirmed == true) _deleting = kind;
    });
    if (confirmed != true) return;
    try {
      await remove();
      if (mounted) {
        _message(kind == 'income' ? 'Income deleted.' : 'Expense deleted.');
      }
    } on Object catch (error) {
      if (mounted) {
        _message(
          failureMessage(error, 'Could not delete the $kind. Try again.'),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = null);
    }
  }

  Widget _total(String key, String label, Money amount) => Card(
    key: ValueKey('summary-$key'),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'THB ${amount.format()}',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ],
      ),
    ),
  );
  Widget _income(IncomeItem item) => Card(
    key: ValueKey('income-${item.id}'),
    child: ListTile(
      title: Text(item.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('THB ${item.amount.format()}'),
          if (item.notes.isNotEmpty) Text(item.notes),
        ],
      ),
      trailing: PopupMenuButton<String>(
        key: ValueKey('income-menu-${item.id}'),
        tooltip: 'Options for ${item.name}',
        enabled: !_busy,
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'edit', child: Text('Edit')),
          PopupMenuItem(value: 'delete', child: Text('Delete')),
        ],
        onSelected: (action) {
          if (action == 'edit') {
            _form(item);
          } else {
            _delete(item);
          }
        },
      ),
    ),
  );
  Widget _data(WorksheetSnapshot data) => ListView(
    key: const ValueKey('worksheet-scroll'),
    padding: const EdgeInsets.all(16),
    children: [
      _total('income', 'Income', data.summary.income),
      _total('expenses', 'Expenses', data.summary.expenses),
      _total('balance', 'Balance', data.summary.balance),
      const SizedBox(height: 16),
      Text('Income items', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (_deleting == 'income')
        const LinearProgressIndicator(semanticsLabel: 'Deleting income'),
      FilledButton.icon(
        onPressed: _busy ? null : () => _form(),
        icon: const Icon(Icons.add),
        label: const Text('Add income'),
      ),
      if (data.income.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text('No income yet. Add your first income.'),
        ),
      for (final item in data.income) _income(item),
      const SizedBox(height: 24),
      Text('Expense categories', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (_deleting == 'expense')
        const LinearProgressIndicator(semanticsLabel: 'Deleting expense'),
      FilledButton.icon(
        onPressed: _busy ? null : () => _expenseForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
      ),
      if (data.expenses.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text('No expenses yet.'),
        ),
      ExpenseGroups(
        data: data,
        enabled: !_busy,
        onEdit: _expenseForm,
        onDelete: _deleteExpense,
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Payment'),
        actions: [
          IconButton(
            tooltip: 'Manage categories',
            icon: const Icon(Icons.category_outlined),
            onPressed: _busy
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CategoryManagementPage(),
                    ),
                  ),
          ),
        ],
      ),
      body: SafeArea(
        child: ref
            .watch(worksheetProvider)
            .when(
              skipLoadingOnRefresh: false,
              loading: () => const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading worksheet',
                ),
              ),
              error: (error, stack) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Could not load worksheet. Your saved data is kept.',
                      ),
                      TextButton(
                        onPressed: () {
                          // Drift can retain a failed open future. Recreate the
                          // connection after storage has been recovered.
                          ref.invalidate(databaseProvider);
                          ref.invalidate(worksheetProvider);
                        },
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              ),
              data: _data,
            ),
      ),
    ),
  );
}
