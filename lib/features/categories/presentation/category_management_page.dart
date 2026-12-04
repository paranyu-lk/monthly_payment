import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/database_providers.dart';
import '../../../core/domain/financial_records.dart';
import '../application/category_providers.dart';
import '../domain/category_rules.dart';
import 'category_form_page.dart';

enum _CategoryAction { addChild, rename, delete }

class CategoryManagementPage extends ConsumerStatefulWidget {
  const CategoryManagementPage({super.key});
  @override
  ConsumerState<CategoryManagementPage> createState() =>
      _CategoryManagementPageState();
}

class _CategoryManagementPageState
    extends ConsumerState<CategoryManagementPage> {
  bool _deleting = false;

  void _message(String text) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _form({CategoryRecord? category, CategoryRecord? parent}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CategoryFormPage(category: category, parent: parent),
      ),
    );
    if (saved == true && mounted) _message('Category saved.');
  }

  Future<void> _delete(CategoryRecord category) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete “${category.name}”?'),
        content: const SingleChildScrollView(
          child: Text(
            'Categories with subcategories or linked items cannot be deleted. Financial records are kept.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete category'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(categoryServiceProvider).delete(category.id);
      if (mounted) _message('Category deleted.');
    } on Object catch (error) {
      if (mounted) {
        _message(
          categoryFailureMessage(
            error,
            'Could not delete the category. Try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Widget _row(CategoryRecord category, {CategoryRecord? parent}) => ListTile(
    key: ValueKey('category-${category.id}'),
    title: Text(category.name),
    subtitle: Text(category.isRoot ? 'Main category' : 'Subcategory'),
    trailing: PopupMenuButton<_CategoryAction>(
      key: ValueKey('category-menu-${category.id}'),
      tooltip: 'Options for ${category.name}',
      enabled: !_deleting,
      itemBuilder: (_) => [
        if (category.isRoot)
          const PopupMenuItem(
            value: _CategoryAction.addChild,
            child: Text('Add subcategory'),
          ),
        const PopupMenuItem(
          value: _CategoryAction.rename,
          child: Text('Rename'),
        ),
        const PopupMenuItem(
          value: _CategoryAction.delete,
          child: Text('Delete category'),
        ),
      ],
      onSelected: (action) {
        switch (action) {
          case _CategoryAction.addChild:
            _form(parent: category);
          case _CategoryAction.rename:
            _form(category: category, parent: parent);
          case _CategoryAction.delete:
            _delete(category);
        }
      },
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Categories')),
    body: SafeArea(
      child: ref
          .watch(categoriesProvider)
          .when(
            loading: () => const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading categories',
              ),
            ),
            error: (error, stack) => Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not load categories.'),
                    TextButton(
                      onPressed: () {
                        ref.invalidate(databaseProvider);
                        ref.invalidate(categoriesProvider);
                      },
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            ),
            data: (categories) => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_deleting)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Deleting category',
                  ),
                FilledButton.icon(
                  onPressed: _deleting ? null : () => _form(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add main category'),
                ),
                if (categories.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No categories yet. Add a main category to get started.',
                    ),
                  ),
                for (final root in categories.where((row) => row.isRoot))
                  Card(
                    child: Column(
                      children: [
                        _row(root),
                        for (final child in categories.where(
                          (row) => row.parentId == root.id,
                        ))
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 24,
                            ),
                            child: _row(child, parent: root),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
    ),
  );
}
