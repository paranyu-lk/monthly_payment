import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/database_providers.dart';
import '../application/category_providers.dart';
import '../domain/category_rules.dart';

/// Controlled reusable fields. Root is required, child is optional and scoped.
class CategoryPicker extends ConsumerWidget {
  const CategoryPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.rootFailure,
    this.childFailure,
  });
  final CategorySelection value;
  final ValueChanged<CategorySelection> onChanged;
  final bool enabled;
  final String? rootFailure;
  final String? childFailure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(categoriesProvider);
    final categories = state.asData?.value;
    final roots = categories?.where((row) => row.isRoot).toList() ?? [];
    final rootId = roots.any((row) => row.id == value.categoryId)
        ? value.categoryId
        : null;
    final children =
        categories
            ?.where((row) => row.parentId == rootId && !row.isRoot)
            .toList() ??
        [];
    final childId = children.any((row) => row.id == value.subcategoryId)
        ? value.subcategoryId
        : null;
    final ready = enabled && categories != null;
    String? unavailable() => state.hasError
        ? 'Could not load categories.'
        : 'Wait for categories to load.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.isLoading)
          const LinearProgressIndicator(semanticsLabel: 'Loading categories'),
        if (state.hasError)
          TextButton(
            onPressed: !enabled
                ? null
                : () {
                    ref.invalidate(databaseProvider);
                    ref.invalidate(categoriesProvider);
                  },
            child: const Text('Retry loading categories'),
          ),
        if (categories != null && roots.isEmpty)
          const Text('Add a main category in Categories before selecting one.'),
        DropdownButtonFormField<int>(
          key: const ValueKey('category-root'),
          initialValue: rootId,
          forceErrorText: rootFailure,
          isExpanded: true,
          itemHeight: null,
          decoration: const InputDecoration(
            labelText: 'Main category',
            border: OutlineInputBorder(),
            errorMaxLines: 3,
          ),
          hint: const Text('Choose a main category'),
          items: [
            for (final root in roots)
              DropdownMenuItem(
                value: root.id,
                child: Text(root.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: ready ? (id) => onChanged(value.withCategory(id)) : null,
          validator: (_) =>
              categories == null ? unavailable() : value.rootError(categories),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<int>(
          key: const ValueKey('category-child'),
          initialValue: childId,
          forceErrorText: childFailure,
          isExpanded: true,
          itemHeight: null,
          decoration: const InputDecoration(
            labelText: 'Subcategory (optional)',
            border: OutlineInputBorder(),
            errorMaxLines: 3,
          ),
          hint: const Text('No subcategory'),
          items: [
            const DropdownMenuItem<int>(child: Text('No subcategory')),
            for (final child in children)
              DropdownMenuItem(
                value: child.id,
                child: Text(child.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: ready && rootId != null
              ? (id) => onChanged(value.withSubcategory(id))
              : null,
          validator: (_) =>
              categories == null ? null : value.childError(categories),
        ),
      ],
    );
  }
}
