import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/database_providers.dart';
import '../../../core/domain/financial_records.dart';
import '../../../core/domain/money.dart';
import '../../categories/domain/category_rules.dart';
import '../../categories/presentation/category_management_page.dart';
import '../../categories/presentation/category_picker.dart';
import '../domain/expense_validation.dart';

class ExpenseFormPage extends ConsumerStatefulWidget {
  const ExpenseFormPage({super.key, this.expense});
  final ExpenseItem? expense;
  @override
  ConsumerState<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends ConsumerState<ExpenseFormPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _notes;
  late final String _initialAmount;
  late final TextEditingController _months;
  late ExpenseType _type;
  late CategorySelection _selection;
  bool _managing = false;
  ExpenseCategoryField? _categoryFailure;
  bool _saving = false;
  bool _confirming = false;
  bool _allowPop = false;
  String? _failure;
  String? _amountFailure;
  @override
  void initState() {
    super.initState();
    _initialAmount = widget.expense?.amount.format().replaceAll(',', '') ?? '';
    _name = TextEditingController(text: widget.expense?.name ?? '');
    _amount = TextEditingController(text: _initialAmount);
    _notes = TextEditingController(text: widget.expense?.notes ?? '');
    _months = TextEditingController(
      text: widget.expense?.monthsRemaining?.toString() ?? '',
    );
    _type = widget.expense?.type ?? ExpenseType.regular;
    _selection = CategorySelection(
      categoryId: widget.expense?.categoryId,
      subcategoryId: widget.expense?.subcategoryId,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _notes.dispose();
    _months.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _name.text != (widget.expense?.name ?? '') ||
      _amount.text != _initialAmount ||
      _notes.text != (widget.expense?.notes ?? '') ||
      _type != (widget.expense?.type ?? ExpenseType.regular) ||
      _selection.categoryId != widget.expense?.categoryId ||
      _selection.subcategoryId != widget.expense?.subcategoryId ||
      (_type == ExpenseType.installment &&
          _months.text != (widget.expense?.monthsRemaining?.toString() ?? ''));
  void _changed(String _) => setState(() {
    _failure = null;
    _amountFailure = null;
    _categoryFailure = null;
  });
  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    try {
      await ref
          .read(worksheetServiceProvider)
          .saveExpense(
            ExpenseItem(
              id: widget.expense?.id,
              name: _name.text,
              amount: Money.parse(_amount.text),
              notes: _notes.text,
              type: _type,
              categoryId: _selection.categoryId!,
              subcategoryId: _selection.subcategoryId,
              monthsRemaining: _type == ExpenseType.installment
                  ? parseRemainingMonths(_months.text)
                  : null,
            ),
          );
      if (!mounted) return;
      _allowPop = true;
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (error is RangeError) {
          _amountFailure =
              'The total exceeds the supported range. Enter a smaller amount.';
        } else if (error is ExpenseCategoryFailure) {
          _categoryFailure = error.field;
        } else {
          _failure = expenseFailureMessage(
            error,
            'Could not save the expense. Your entries are kept. Try again.',
          );
        }
      });
      _form.currentState!.validate();
    }
  }

  Future<void> _leave(bool didPop) async {
    if (didPop || _saving || _confirming) return;
    if (!_dirty) {
      _allowPop = true;
      Navigator.of(context).pop();
      return;
    }
    _confirming = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your unsaved changes will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard changes'),
          ),
        ],
      ),
    );
    _confirming = false;
    if (discard == true && mounted) {
      _allowPop = true;
      Navigator.of(context).pop();
    }
  }

  Future<void> _manageCategories() async {
    if (_saving || _managing) return;
    _managing = true;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.removeCurrentSnackBar();
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => const CategoryManagementPage()),
      );
    } finally {
      _managing = false;
      if (mounted) {
        messenger.clearSnackBars();
        messenger.removeCurrentSnackBar();
      }
    }
  }

  Widget _preview() {
    if (expenseAmountError(_amount.text) != null ||
        remainingMonthsError(_months.text) != null ||
        installmentProductError(_amount.text, _months.text) != null) {
      return const SizedBox.shrink();
    }
    final count = parseRemainingMonths(_months.text);
    final amount = Money.parse(_amount.text);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        '${count == 0 ? 'Completed · ' : ''}THB ${amount.format()} × $count months = THB ${(amount * count).format()}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope<bool>(
    canPop: _allowPop,
    onPopInvokedWithResult: (popped, _) => _leave(popped),
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.expense == null ? 'Add expense' : 'Edit expense'),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            key: const ValueKey('expense-form-scroll'),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const ValueKey('expense-name'),
                  controller: _name,
                  enabled: !_saving,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Expense name',
                    border: OutlineInputBorder(),
                    errorMaxLines: 4,
                  ),
                  validator: expenseNameError,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  onChanged: _changed,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<ExpenseType>(
                  key: const ValueKey('expense-type'),
                  initialValue: _type,
                  isExpanded: true,
                  itemHeight: null,
                  decoration: const InputDecoration(
                    labelText: 'Expense type',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: ExpenseType.regular,
                      child: Text('Regular'),
                    ),
                    DropdownMenuItem(
                      value: ExpenseType.installment,
                      child: Text('Installment'),
                    ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value == null || value == _type) return;
                          _changed('');
                          setState(() {
                            _type = value;
                            _months.clear();
                          });
                        },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('expense-amount'),
                  controller: _amount,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Amount (THB)',
                    helperText: 'Monthly amount for installments.',
                    helperMaxLines: 3,
                    border: OutlineInputBorder(),
                    errorMaxLines: 4,
                  ),
                  validator: (value) =>
                      _amountFailure ?? expenseAmountError(value),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  onChanged: _changed,
                  onFieldSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 16),
                if (_type == ExpenseType.installment) ...[
                  TextFormField(
                    key: const ValueKey('expense-months'),
                    controller: _months,
                    enabled: !_saving,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Months remaining',
                      helperText: 'Edit manually. Zero means Completed.',
                      helperMaxLines: 3,
                      border: OutlineInputBorder(),
                      errorMaxLines: 5,
                    ),
                    validator: (value) =>
                        remainingMonthsError(value) ??
                        installmentProductError(_amount.text, value!),
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    onChanged: _changed,
                    onFieldSubmitted: (_) => _save(),
                  ),
                  _preview(),
                  const SizedBox(height: 16),
                ],
                CategoryPicker(
                  value: _selection,
                  enabled: !_saving,
                  rootFailure: _categoryFailure == ExpenseCategoryField.main
                      ? 'Choose a valid main category.'
                      : null,
                  childFailure: _categoryFailure == ExpenseCategoryField.child
                      ? 'Choose a matching subcategory.'
                      : null,
                  onChanged: (value) {
                    _changed('');
                    setState(() => _selection = value);
                  },
                ),
                TextButton(
                  onPressed: _saving ? null : _manageCategories,
                  child: const Text('Manage categories'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('expense-notes'),
                  controller: _notes,
                  enabled: !_saving,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: _changed,
                ),
                if (_failure case final failure?) ...[
                  const SizedBox(height: 12),
                  Text(
                    failure,
                    semanticsLabel: failure,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                if (_saving)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: LinearProgressIndicator(
                      semanticsLabel: 'Saving expense',
                    ),
                  ),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving' : 'Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
