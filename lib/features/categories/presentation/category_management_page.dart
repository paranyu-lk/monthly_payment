import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    if (saved == true && mounted) _message('บันทึกหมวดแล้ว');
  }

  Future<void> _delete(CategoryRecord category) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('ลบหมวด “${category.name}” หรือไม่?'),
        content: const SingleChildScrollView(
          child: Text(
            'หากหมวดนี้ยังมีหมวดย่อยหรือรายการอ้างอิงอยู่ จะลบไม่ได้ และรายการการเงินจะไม่ถูกลบตาม',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ลบหมวด'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(categoryServiceProvider).delete(category.id);
      if (mounted) _message('ลบหมวดแล้ว');
    } on Object catch (error) {
      if (mounted) {
        _message(
          categoryFailureMessage(error, 'ลบหมวดไม่สำเร็จ โปรดลองอีกครั้ง'),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Widget _row(CategoryRecord category, {CategoryRecord? parent}) => ListTile(
    key: ValueKey('category-${category.id}'),
    title: Text(category.name),
    subtitle: Text(category.isRoot ? 'หมวดใหญ่' : 'หมวดย่อย'),
    trailing: PopupMenuButton<_CategoryAction>(
      key: ValueKey('category-menu-${category.id}'),
      tooltip: 'ตัวเลือกหมวด ${category.name}',
      enabled: !_deleting,
      itemBuilder: (_) => [
        if (category.isRoot)
          const PopupMenuItem(
            value: _CategoryAction.addChild,
            child: Text('เพิ่มหมวดย่อย'),
          ),
        const PopupMenuItem(
          value: _CategoryAction.rename,
          child: Text('แก้ชื่อ'),
        ),
        const PopupMenuItem(
          value: _CategoryAction.delete,
          child: Text('ลบหมวด'),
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
    appBar: AppBar(title: const Text('หมวดหมู่')),
    body: SafeArea(
      child: ref
          .watch(categoriesProvider)
          .when(
            loading: () => const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'กำลังโหลดหมวดหมู่',
              ),
            ),
            error: (error, stack) => Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('โหลดหมวดหมู่ไม่สำเร็จ'),
                    TextButton(
                      onPressed: () => ref.invalidate(categoriesProvider),
                      child: const Text('ลองอีกครั้ง'),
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
                    semanticsLabel: 'กำลังลบหมวดหมู่',
                  ),
                FilledButton.icon(
                  onPressed: _deleting ? null : () => _form(),
                  icon: const Icon(Icons.add),
                  label: const Text('เพิ่มหมวดใหญ่'),
                ),
                if (categories.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('ยังไม่มีหมวดหมู่ เริ่มจากเพิ่มหมวดใหญ่'),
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
