import 'dart:async';

import 'package:monthly_payment/core/domain/financial_records.dart';

final class ControlledIncomeRepository implements IncomeRepository {
  ControlledIncomeRepository(this.delegate);
  final IncomeRepository delegate;
  bool failReads = false;
  bool failWrites = false;
  Completer<void>? writeGate;
  int saves = 0;
  int deletes = 0;
  @override
  Future<List<IncomeItem>> getAll() async {
    if (failReads) throw StateError('Injected read failure');
    return delegate.getAll();
  }

  @override
  Future<IncomeItem?> getById(int id) => delegate.getById(id);
  @override
  Stream<List<IncomeItem>> watchAll() => delegate.watchAll();
  @override
  Future<int> save(IncomeItem item) async {
    saves++;
    await writeGate?.future;
    if (failWrites) throw StateError('Injected SQL detail');
    return delegate.save(item);
  }

  @override
  Future<void> delete(int id) async {
    deletes++;
    await writeGate?.future;
    if (failWrites) throw StateError('Injected SQL detail');
    await delegate.delete(id);
  }
}
