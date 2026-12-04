import 'package:flutter/material.dart';

import '../../../core/domain/financial_records.dart';
import '../../worksheet/domain/worksheet_snapshot.dart';

class ExpenseGroups extends StatelessWidget {
  const ExpenseGroups({
    super.key,
    required this.data,
    required this.enabled,
    required this.onEdit,
    required this.onDelete,
  });
  final WorksheetSnapshot data;
  final bool enabled;
  final ValueChanged<ExpenseItem> onEdit;
  final ValueChanged<ExpenseItem> onDelete;

  Widget _item(ExpenseItem item) => Card(
    key: ValueKey('expense-${item.id}'),
    child: ListTile(
      title: Text(item.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.type == ExpenseType.regular ? 'Regular' : 'Installment'),
          Text('THB ${item.amount.format()}'),
          if (item.type == ExpenseType.installment) ...[
            if (item.isCompleted) const Text('Completed'),
            Text(
              'THB ${item.amount.format()} × ${item.monthsRemaining} months = THB ${item.remainingAmount!.format()}',
            ),
          ],
          if (item.notes.isNotEmpty) Text(item.notes),
        ],
      ),
      trailing: PopupMenuButton<String>(
        key: ValueKey('expense-menu-${item.id}'),
        tooltip: 'Options for ${item.name}',
        enabled: enabled,
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'edit', child: Text('Edit')),
          PopupMenuItem(value: 'delete', child: Text('Delete')),
        ],
        onSelected: (action) =>
            action == 'edit' ? onEdit(item) : onDelete(item),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final root in data.categories.where((c) => c.isRoot))
        Card(
          key: ValueKey('expense-category-${root.id}'),
          child: ExpansionTile(
            key: PageStorageKey('expense-root-tile-${root.id}'),
            title: Text(root.name),
            subtitle: Text(
              'THB ${data.summary.mainTotals[root.id]!.format()}',
              key: ValueKey('main-total-${root.id}'),
            ),
            childrenPadding: const EdgeInsets.only(
              left: 8,
              right: 8,
              bottom: 8,
            ),
            children: [
              for (final item in data.expenses.where(
                (e) => e.categoryId == root.id && e.subcategoryId == null,
              ))
                _item(item),
              for (final child in data.categories.where(
                (c) => c.parentId == root.id,
              ))
                ExpansionTile(
                  key: PageStorageKey('expense-subcategory-${child.id}'),
                  title: Text(child.name),
                  subtitle: Text(
                    'THB ${data.summary.subcategoryTotals[child.id]!.format()}',
                    key: ValueKey('child-total-${child.id}'),
                  ),
                  children: [
                    for (final item in data.expenses.where(
                      (e) => e.subcategoryId == child.id,
                    ))
                      _item(item),
                    if (!data.expenses.any((e) => e.subcategoryId == child.id))
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No expenses in this subcategory.'),
                      ),
                  ],
                ),
              if (!data.expenses.any((e) => e.categoryId == root.id))
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No expenses in this category.'),
                ),
            ],
          ),
        ),
    ],
  );
}
