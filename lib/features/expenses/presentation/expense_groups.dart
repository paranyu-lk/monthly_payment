import 'package:flutter/material.dart';

import '../../../core/domain/financial_records.dart';
import '../../../core/domain/money.dart';
import '../../../core/presentation/worksheet_widgets.dart';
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

  Widget _item(ExpenseItem item) => WorksheetRecordRow(
    key: ValueKey('expense-${item.id}'),
    name: item.name,
    amount: item.amount,
    details: [
      Text(item.type == ExpenseType.regular ? 'Regular' : 'Installment'),
      if (item.type == ExpenseType.installment) ...[
        if (item.isCompleted)
          Builder(
            builder: (context) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text('Completed'),
            ),
          ),
        Text('${item.monthsRemaining} months remaining · Edit manually'),
        Text(
          'THB ${item.amount.format()} × ${item.monthsRemaining} months = THB ${item.remainingAmount!.format()}',
        ),
      ],
      if (item.notes.isNotEmpty) Text(item.notes),
    ],
    menu: PopupMenuButton<String>(
      key: ValueKey('expense-menu-${item.id}'),
      tooltip: 'Options for ${item.name}',
      enabled: enabled,
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'edit', child: Text('Edit')),
        PopupMenuItem(value: 'delete', child: Text('Delete')),
      ],
      onSelected: (action) => action == 'edit' ? onEdit(item) : onDelete(item),
    ),
  );

  Widget _header(String name, Money amount, String totalKey) => LayoutBuilder(
    builder: (context, constraints) {
      final title = Text(name, style: Theme.of(context).textTheme.titleMedium);
      final value = Text(
        'THB ${amount.format()}',
        key: ValueKey(totalKey),
        style: Theme.of(context).textTheme.titleSmall,
      );
      if (constraints.maxWidth < 240 ||
          MediaQuery.textScalerOf(context).scale(14) > 18) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [title, const SizedBox(height: 6), value],
        );
      }
      return Row(
        children: [
          Expanded(child: title),
          const SizedBox(width: 12),
          Flexible(child: value),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final root in data.categories.where((c) => c.isRoot))
        Container(
          key: ValueKey('expense-category-${root.id}'),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ),
          child: ExpansionTile(
            key: PageStorageKey('expense-root-tile-${root.id}'),
            tilePadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.folder_outlined),
            ),
            title: _header(
              root.name,
              data.summary.mainTotals[root.id]!,
              'main-total-${root.id}',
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
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  title: _header(
                    child.name,
                    data.summary.subcategoryTotals[child.id]!,
                    'child-total-${child.id}',
                  ),
                  children: [
                    for (final item in data.expenses.where(
                      (e) => e.subcategoryId == child.id,
                    ))
                      _item(item),
                    if (!data.expenses.any((e) => e.subcategoryId == child.id))
                      const WorksheetNotice(
                        message: 'No expenses in this subcategory.',
                        icon: Icons.receipt_long_outlined,
                      ),
                  ],
                ),
              if (!data.expenses.any((e) => e.categoryId == root.id))
                const WorksheetNotice(
                  message: 'No expenses in this category.',
                  icon: Icons.receipt_long_outlined,
                ),
            ],
          ),
        ),
    ],
  );
}
