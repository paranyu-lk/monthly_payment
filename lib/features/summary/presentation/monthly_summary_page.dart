import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/application/clock_provider.dart';
import '../../../core/domain/money.dart';
import '../../../core/presentation/thai_calendar.dart';
import '../../categories/presentation/category_management_page.dart';

/// First-launch shell. Repository-backed summaries arrive with the data features.
class MonthlySummaryPage extends ConsumerWidget {
  const MonthlySummaryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(currentMonthProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('แผนรายเดือน'),
        actions: [
          IconButton(
            tooltip: 'จัดการหมวดหมู่',
            icon: const Icon(Icons.category_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const CategoryManagementPage(),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              thaiMonthLabel(month),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            for (final label in const [
              'รายรับรวม',
              'ภาระรวม',
              'จ่ายแล้ว',
              'ยังต้องจ่าย',
              'เงินเหลือตามแผน',
            ])
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${Money.zero.format()} บาท',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),
            const Text('ยังไม่มีภาระในเดือนนี้'),
            const SizedBox(height: 8),
            const Text('เริ่มวางแผนด้วยรายรับ หมวดหมู่ และภาระจ่ายของคุณ'),
          ],
        ),
      ),
    );
  }
}
