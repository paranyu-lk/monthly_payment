import 'package:drift/drift.dart';

import '../../features/worksheet/domain/worksheet_summary.dart';
import '../domain/financial_records.dart';
import '../domain/money.dart';
import 'app_database.dart';

String _name(String name) {
  if (name.trim().isEmpty) throw ArgumentError('Enter a category name.');
  return name.trim();
}

void _requireOne(int count, int id) {
  if (count != 1) throw StateError('Record $id does not exist.');
}

final class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db);
  final AppDatabase _db;
  CategoryRecord _map(DbCategory row) =>
      CategoryRecord(id: row.id, name: row.name, parentId: row.parentId);
  SimpleSelectStatement<Categories, DbCategory> _all() =>
      _db.select(_db.categories)..orderBy([(r) => OrderingTerm.asc(r.id)]);
  @override
  Future<List<CategoryRecord>> getAll() async {
    await _db.ready();
    return (await _all().get()).map(_map).toList();
  }

  @override
  Stream<List<CategoryRecord>> watchAll() async* {
    await _db.ready();
    yield* _all().watch().map((rows) => rows.map(_map).toList());
  }

  @override
  Future<int> create(String name, {int? parentId}) async {
    await _db.ready();
    return _db
        .into(_db.categories)
        .insert(
          CategoriesCompanion.insert(
            name: _name(name),
            parentId: Value(parentId),
          ),
        );
  }

  @override
  Future<void> rename(int id, String name) async {
    await _db.ready();
    _requireOne(
      await (_db.update(_db.categories)..where((r) => r.id.equals(id))).write(
        CategoriesCompanion(name: Value(_name(name))),
      ),
      id,
    );
  }

  @override
  Future<void> delete(int id) async {
    await _db.ready();
    await _db.transaction(() async {
      final child =
          await (_db.select(_db.categories)
                ..where((r) => r.parentId.equals(id))
                ..limit(1))
              .get();
      final expenses =
          await (_db.select(_db.expenseItems)
                ..where(
                  (r) => r.categoryId.equals(id) | r.subcategoryId.equals(id),
                )
                ..limit(1))
              .get();
      if (child.isNotEmpty || expenses.isNotEmpty) throw const CategoryInUse();
      _requireOne(
        await (_db.delete(_db.categories)..where((r) => r.id.equals(id))).go(),
        id,
      );
    });
  }
}

Future<void> _validateTotals(AppDatabase db) async {
  WorksheetSummary.calculate(
    categories: await DriftCategoryRepository(db).getAll(),
    income: await DriftIncomeRepository(db).getAll(),
    expenses: await DriftExpenseRepository(db).getAll(),
  );
}

final class DriftIncomeRepository implements IncomeRepository {
  DriftIncomeRepository(this._db);
  final AppDatabase _db;
  IncomeItem _map(DbIncomeItem r) => IncomeItem(
    id: r.id,
    name: r.name,
    amount: Money.fromSatang(r.amountSatang),
    notes: r.notes,
  );
  SimpleSelectStatement<IncomeItems, DbIncomeItem> _all() =>
      _db.select(_db.incomeItems)..orderBy([(r) => OrderingTerm.asc(r.id)]);
  @override
  Future<List<IncomeItem>> getAll() async {
    await _db.ready();
    return (await _all().get()).map(_map).toList();
  }

  @override
  Stream<List<IncomeItem>> watchAll() async* {
    await _db.ready();
    yield* _all().watch().map((rows) => rows.map(_map).toList());
  }

  @override
  Future<IncomeItem?> getById(int id) async {
    await _db.ready();
    final row = await (_db.select(
      _db.incomeItems,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<int> save(IncomeItem item) async {
    await _db.ready();
    return _db.transaction(() async {
      final values = IncomeItemsCompanion.insert(
        name: item.name,
        amountSatang: item.amount.satang,
        notes: Value(item.notes),
      );
      int id;
      if (item.id == null) {
        id = await _db.into(_db.incomeItems).insert(values);
      } else {
        id = item.id!;
        _requireOne(
          await (_db.update(
            _db.incomeItems,
          )..where((r) => r.id.equals(id))).write(values),
          id,
        );
      }
      await _validateTotals(_db);
      return id;
    });
  }

  @override
  Future<void> delete(int id) async {
    await _db.ready();
    await _db.transaction(() async {
      _requireOne(
        await (_db.delete(_db.incomeItems)..where((r) => r.id.equals(id))).go(),
        id,
      );
      await _validateTotals(_db);
    });
  }
}

final class DriftExpenseRepository implements ExpenseRepository {
  DriftExpenseRepository(this._db);
  final AppDatabase _db;
  ExpenseItem _map(DbExpenseItem r) => ExpenseItem(
    id: r.id,
    name: r.name,
    amount: Money.fromSatang(r.amountSatang),
    type: ExpenseType.values.byName(r.type),
    categoryId: r.categoryId,
    subcategoryId: r.subcategoryId,
    monthsRemaining: r.monthsRemaining,
    notes: r.notes,
  );
  SimpleSelectStatement<ExpenseItems, DbExpenseItem> _all() =>
      _db.select(_db.expenseItems)..orderBy([(r) => OrderingTerm.asc(r.id)]);
  @override
  Future<List<ExpenseItem>> getAll() async {
    await _db.ready();
    return (await _all().get()).map(_map).toList();
  }

  @override
  Stream<List<ExpenseItem>> watchAll() async* {
    await _db.ready();
    yield* _all().watch().map((rows) => rows.map(_map).toList());
  }

  @override
  Future<ExpenseItem?> getById(int id) async {
    await _db.ready();
    final row = await (_db.select(
      _db.expenseItems,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<int> save(ExpenseItem item) async {
    await _db.ready();
    return _db.transaction(() async {
      final values = ExpenseItemsCompanion.insert(
        name: item.name,
        amountSatang: item.amount.satang,
        type: item.type.name,
        categoryId: item.categoryId,
        subcategoryId: Value(item.subcategoryId),
        monthsRemaining: Value(item.monthsRemaining),
        notes: Value(item.notes),
      );
      int id;
      if (item.id == null) {
        id = await _db.into(_db.expenseItems).insert(values);
      } else {
        id = item.id!;
        _requireOne(
          await (_db.update(
            _db.expenseItems,
          )..where((r) => r.id.equals(id))).write(values),
          id,
        );
      }
      await _validateTotals(_db);
      return id;
    });
  }

  @override
  Future<void> delete(int id) async {
    await _db.ready();
    await _db.transaction(() async {
      _requireOne(
        await (_db.delete(
          _db.expenseItems,
        )..where((r) => r.id.equals(id))).go(),
        id,
      );
      await _validateTotals(_db);
    });
  }
}

final class DriftUnitOfWork implements UnitOfWork {
  DriftUnitOfWork(this._db);
  final AppDatabase _db;
  @override
  Future<T> run<T>(Future<T> Function() body) async {
    await _db.ready();
    return _db.transaction(body);
  }
}
