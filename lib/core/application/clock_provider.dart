import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/clock.dart';
import '../domain/year_month.dart';

final clockProvider = Provider<Clock>((ref) => const SystemClock());

final currentMonthProvider = Provider<YearMonth>(
  (ref) => ref.watch(clockProvider).today().yearMonth,
);
