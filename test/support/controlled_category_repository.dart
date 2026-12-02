import 'dart:async';

import 'package:monthly_payment/core/domain/financial_records.dart';

/// Failure/pending controls surround a real repository; persistence stays SQLite.
final class ControlledCategoryRepository implements CategoryRepository {
  ControlledCategoryRepository(this.delegate);
  final CategoryRepository delegate;
  bool failWatch = false;
  bool failWrites = false;
  Completer<void>? watchGate;
  Completer<void>? writeGate;
  int creates = 0;
  int renames = 0;
  int deletes = 0;

  Future<void> _beforeWrite() async {
    await writeGate?.future;
    if (failWrites) throw StateError('Injected storage failure');
  }

  @override
  Future<int> create(String name, {int? parentId}) async {
    creates++;
    await _beforeWrite();
    return delegate.create(name, parentId: parentId);
  }

  @override
  Future<List<CategoryRecord>> getAll() => delegate.getAll();
  @override
  Stream<List<CategoryRecord>> watchAll() async* {
    await watchGate?.future;
    if (failWatch) throw StateError('Injected loading failure');
    yield* delegate.watchAll();
  }

  @override
  Future<void> rename(int id, String name) async {
    renames++;
    await _beforeWrite();
    await delegate.rename(id, name);
  }

  @override
  Future<void> delete(int id) async {
    deletes++;
    await _beforeWrite();
    await delegate.delete(id);
  }
}
