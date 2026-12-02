import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/financial_records.dart';
import '../application/category_providers.dart';
import '../domain/category_rules.dart';

class CategoryFormPage extends ConsumerStatefulWidget {
  const CategoryFormPage({super.key, this.category, this.parent});
  final CategoryRecord? category;
  final CategoryRecord? parent;

  @override
  ConsumerState<CategoryFormPage> createState() => _CategoryFormPageState();
}

class _CategoryFormPageState extends ConsumerState<CategoryFormPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  bool _saving = false;
  bool _allowPop = false;
  bool _confirming = false;
  String? _failure;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.category?.name ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _dirty => _name.text != (widget.category?.name ?? '');

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    try {
      final service = ref.read(categoryServiceProvider);
      if (widget.category case final category?) {
        await service.rename(category.id, _name.text);
      } else {
        await service.create(_name.text, parentId: widget.parent?.id);
      }
      if (!mounted) return;
      _allowPop = true;
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failure = categoryFailureMessage(
          error,
          'Could not save the category. Try again.',
        );
      });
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
  Widget build(BuildContext context) {
    final child = widget.parent != null || widget.category?.parentId != null;
    final title = widget.category == null
        ? (child ? 'Add subcategory' : 'Add main category')
        : (child ? 'Rename subcategory' : 'Rename main category');
    return PopScope<bool>(
      // Inspect the controller at pop time, even if typing has not rebuilt yet.
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) => _leave(didPop),
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.parent case final parent?) ...[
                  Text('Main category: ${parent.name}'),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  key: const ValueKey('category-name'),
                  controller: _name,
                  enabled: !_saving,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Category name',
                    border: OutlineInputBorder(),
                  ),
                  validator: categoryNameError,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  onChanged: (_) => setState(() => _failure = null),
                  onFieldSubmitted: (_) => _save(),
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
                      semanticsLabel: 'Saving category',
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
    );
  }
}
