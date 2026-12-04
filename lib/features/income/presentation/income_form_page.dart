import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/database_providers.dart';
import '../../../core/domain/financial_records.dart';
import '../../../core/domain/money.dart';
import '../domain/income_validation.dart';

class IncomeFormPage extends ConsumerStatefulWidget {
  const IncomeFormPage({super.key, this.income});
  final IncomeItem? income;
  @override
  ConsumerState<IncomeFormPage> createState() => _IncomeFormPageState();
}

class _IncomeFormPageState extends ConsumerState<IncomeFormPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _notes;
  late final String _initialAmount;
  bool _saving = false;
  bool _confirming = false;
  bool _allowPop = false;
  String? _failure;
  String? _amountFailure;
  @override
  void initState() {
    super.initState();
    _initialAmount = widget.income?.amount.format().replaceAll(',', '') ?? '';
    _name = TextEditingController(text: widget.income?.name ?? '');
    _amount = TextEditingController(text: _initialAmount);
    _notes = TextEditingController(text: widget.income?.notes ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _name.text != (widget.income?.name ?? '') ||
      _amount.text != _initialAmount ||
      _notes.text != (widget.income?.notes ?? '');
  void _changed(String _) => setState(() {
    _failure = null;
    _amountFailure = null;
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
          .saveIncome(
            IncomeItem(
              id: widget.income?.id,
              name: _name.text,
              amount: Money.parse(_amount.text),
              notes: _notes.text,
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
        } else {
          _failure = incomeFailureMessage(
            error,
            'Could not save the income. Your entries are kept. Try again.',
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

  @override
  Widget build(BuildContext context) => PopScope<bool>(
    canPop: _allowPop,
    onPopInvokedWithResult: (popped, _) => _leave(popped),
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.income == null ? 'Add income' : 'Edit income'),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            key: const ValueKey('income-form-scroll'),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const ValueKey('income-name'),
                  controller: _name,
                  enabled: !_saving,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Income name',
                    border: OutlineInputBorder(),
                    errorMaxLines: 4,
                  ),
                  validator: incomeNameError,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  onChanged: _changed,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('income-amount'),
                  controller: _amount,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Amount (THB)',
                    border: OutlineInputBorder(),
                    errorMaxLines: 4,
                  ),
                  validator: (value) =>
                      _amountFailure ?? incomeAmountError(value),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  onChanged: _changed,
                  onFieldSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('income-notes'),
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
                      semanticsLabel: 'Saving income',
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
