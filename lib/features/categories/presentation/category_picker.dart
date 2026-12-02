import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/category_providers.dart';
import '../domain/category_rules.dart';

/// Controlled reusable fields. Root is required, child is optional and scoped.
class CategoryPicker extends ConsumerWidget {
  const CategoryPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });
  final CategorySelection value;
  final ValueChanged<CategorySelection> onChanged;
  final bool enabled;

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
    String? unavailable() =>
        state.hasError ? 'โหลดหมวดหมู่ไม่สำเร็จ' : 'รอโหลดหมวดหมู่';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.isLoading)
          const LinearProgressIndicator(semanticsLabel: 'กำลังโหลดหมวดหมู่'),
        if (state.hasError)
          TextButton(
            onPressed: () => ref.invalidate(categoriesProvider),
            child: const Text('ลองโหลดหมวดหมู่อีกครั้ง'),
          ),
        if (categories != null && roots.isEmpty)
          const Text('เพิ่มหมวดใหญ่ในหน้าหมวดหมู่ก่อนเลือก'),
        DropdownButtonFormField<int>(
          key: const ValueKey('category-root'),
          initialValue: rootId,
          isExpanded: true,
          itemHeight: null,
          decoration: const InputDecoration(
            labelText: 'หมวดใหญ่',
            border: OutlineInputBorder(),
            errorMaxLines: 3,
          ),
          hint: const Text('เลือกหมวดใหญ่'),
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
          isExpanded: true,
          itemHeight: null,
          decoration: const InputDecoration(
            labelText: 'หมวดย่อย (ไม่บังคับ)',
            border: OutlineInputBorder(),
            errorMaxLines: 3,
          ),
          hint: const Text('ไม่เลือกหมวดย่อย'),
          items: [
            const DropdownMenuItem<int>(child: Text('ไม่เลือกหมวดย่อย')),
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
