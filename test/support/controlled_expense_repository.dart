import 'dart:async';

import 'package:monthly_payment/core/domain/financial_records.dart';

final class ControlledExpenseRepository implements ExpenseRepository {
  ControlledExpenseRepository(this.delegate);
  final ExpenseRepository delegate;
  bool failReads = false;
  bool failWrites = false;
  Completer<void>? writeGate;
  int saves = 0;
  int deletes = 0;
  @override
  Future<List<ExpenseItem>> getAll() async {
    if (failReads) throw StateError('Private SQL');
    return delegate.getAll();
  }

  @override
  Future<ExpenseItem?> getById(int id) => delegate.getById(id);
  @override
  Stream<List<ExpenseItem>> watchAll() => delegate.watchAll();
  @override
  Future<int> save(ExpenseItem item) async {
    saves++;
    await writeGate?.future;
    if (failWrites) throw StateError('Private SQL');
    return delegate.save(item);
  }

  @override
  Future<void> delete(int id) async {
    deletes++;
    await writeGate?.future;
    if (failWrites) throw StateError('Private SQL');
    return delegate.delete(id);
  }
}
