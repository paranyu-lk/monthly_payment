import 'package:drift/drift.dart';

import '../domain/financial_records.dart';
import '../domain/local_date.dart';
import '../domain/money.dart';
import '../domain/year_month.dart';
import 'app_database.dart';

String _name(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) throw ArgumentError.value(name, 'name', 'Required');
  return trimmed;
}

void _requireOne(int affected, int id) {
  if (affected != 1) throw StateError('Record $id does not exist');
}

final class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db);
  final AppDatabase _db;

  CategoryRecord _map(DbCategory row) =>
      CategoryRecord(id: row.id, name: row.name, parentId: row.parentId);

  @override
  Future<int> create(String name, {int? parentId}) => _db
      .into(_db.categories)
      .insert(
        CategoriesCompanion.insert(
          name: _name(name),
          parentId: Value(parentId),
        ),
      );

  SimpleSelectStatement<Categories, DbCategory> _all() =>
      _db.select(_db.categories)..orderBy([(row) => OrderingTerm.asc(row.id)]);

  @override
  Future<List<CategoryRecord>> getAll() async =>
      (await _all().get()).map(_map).toList();

  @override
  Stream<List<CategoryRecord>> watchAll() =>
      _all().watch().map((rows) => rows.map(_map).toList());

  @override
  Future<void> rename(int id, String name) async {
    _requireOne(
      await (_db.update(_db.categories)..where((row) => row.id.equals(id)))
          .write(CategoriesCompanion(name: Value(_name(name)))),
      id,
    );
  }

  @override
  Future<void> delete(int id) async {
    await _db.transaction(() async {
      final children =
          await (_db.select(_db.categories)
                ..where((row) => row.parentId.equals(id))
                ..limit(1))
              .get();
      final versions =
          await (_db.select(_db.planVersions)
                ..where(
                  (row) =>
                      row.categoryId.equals(id) | row.subcategoryId.equals(id),
                )
                ..limit(1))
              .get();
      final expenses =
          await (_db.select(_db.expenseEntries)
                ..where(
                  (row) =>
                      row.categoryId.equals(id) | row.subcategoryId.equals(id),
                )
                ..limit(1))
              .get();
      if (children.isNotEmpty || versions.isNotEmpty || expenses.isNotEmpty) {
        throw const CategoryInUse();
      }
      _requireOne(
        await (_db.delete(
          _db.categories,
        )..where((row) => row.id.equals(id))).go(),
        id,
      );
    });
  }
}

final class DriftRecurringRepository implements RecurringRepository {
  DriftRecurringRepository(this._db);
  final AppDatabase _db;

  PlanTemplate _template(DbPlanTemplate row) => PlanTemplate(
    id: row.id,
    kind: EntryKind.values.byName(row.kind),
    stoppedFrom: row.stoppedFrom == null
        ? null
        : YearMonth.parse(row.stoppedFrom!),
  );

  PlanVersion _version(DbPlanVersion row) => PlanVersion(
    id: row.id,
    templateId: row.templateId,
    kind: EntryKind.values.byName(row.kind),
    fromMonth: YearMonth.parse(row.fromMonth),
    untilMonth: row.untilMonth == null
        ? null
        : YearMonth.parse(row.untilMonth!),
    isSuperseded: row.isSuperseded,
    name: row.name,
    amount: Money.fromSatang(row.amountSatang),
    expenseKind: row.expenseKind == null
        ? null
        : ExpenseKind.values.byName(row.expenseKind!),
    categoryId: row.categoryId,
    subcategoryId: row.subcategoryId,
    dueDay: row.dueDay,
    installmentCount: row.installmentCount,
    notes: row.notes,
  );

  @override
  Future<int> createTemplate(EntryKind kind) => _db
      .into(_db.planTemplates)
      .insert(PlanTemplatesCompanion.insert(kind: kind.name));

  @override
  Future<PlanTemplate?> getTemplate(int id) async {
    final row = await (_db.select(
      _db.planTemplates,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    return row == null ? null : _template(row);
  }

  @override
  Future<List<PlanTemplate>> getTemplates() async =>
      (await (_db.select(
            _db.planTemplates,
          )..orderBy([(row) => OrderingTerm.asc(row.id)])).get())
          .map(_template)
          .toList();

  @override
  Future<void> setStoppedFrom(int id, YearMonth? month) async {
    _requireOne(
      await (_db.update(_db.planTemplates)..where((row) => row.id.equals(id)))
          .write(PlanTemplatesCompanion(stoppedFrom: Value(month?.toString()))),
      id,
    );
  }

  @override
  Future<int> saveVersion(PlanVersion version) async {
    final values = PlanVersionsCompanion.insert(
      templateId: version.templateId,
      kind: version.kind.name,
      fromMonth: version.fromMonth.toString(),
      untilMonth: Value(version.untilMonth?.toString()),
      isSuperseded: Value(version.isSuperseded),
      name: _name(version.name),
      amountSatang: version.amount.satang,
      expenseKind: Value(version.expenseKind?.name),
      categoryId: Value(version.categoryId),
      subcategoryId: Value(version.subcategoryId),
      dueDay: Value(version.dueDay),
      installmentCount: Value(version.installmentCount),
      notes: Value(version.notes),
    );
    if (version.id == null) return _db.into(_db.planVersions).insert(values);
    _requireOne(
      await (_db.update(
        _db.planVersions,
      )..where((row) => row.id.equals(version.id!))).write(values),
      version.id!,
    );
    return version.id!;
  }

  @override
  Future<List<PlanVersion>> getVersions(int templateId) async =>
      (await (_db.select(_db.planVersions)
                ..where((row) => row.templateId.equals(templateId))
                ..orderBy([
                  (row) => OrderingTerm.asc(row.fromMonth),
                  (row) => OrderingTerm.asc(row.id),
                ]))
              .get())
          .map(_version)
          .toList();
}

final class DriftExpenseRepository implements ExpenseRepository {
  DriftExpenseRepository(this._db);
  final AppDatabase _db;

  ExpenseRecord _map(DbExpenseEntry row) => ExpenseRecord(
    id: row.id,
    sourceTemplateId: row.sourceTemplateId,
    sourceVersionId: row.sourceVersionId,
    month: YearMonth.parse(row.month),
    name: row.name,
    kind: ExpenseKind.values.byName(row.expenseKind),
    planned: Money.fromSatang(row.plannedSatang),
    actual: row.actualSatang == null
        ? null
        : Money.fromSatang(row.actualSatang!),
    categoryId: row.categoryId,
    subcategoryId: row.subcategoryId,
    dueOn: row.dueOn == null ? null : LocalDate.parse(row.dueOn!),
    paidOn: row.paidOn == null ? null : LocalDate.parse(row.paidOn!),
    isOverride: row.isOverride,
    isCancelled: row.isCancelled,
    installmentNumber: row.installmentNumber,
    installmentCount: row.installmentCount,
    notes: row.notes,
  );

  @override
  Future<int> save(ExpenseRecord expense) async {
    final values = ExpenseEntriesCompanion.insert(
      sourceTemplateId: Value(expense.sourceTemplateId),
      sourceVersionId: Value(expense.sourceVersionId),
      month: expense.month.toString(),
      name: _name(expense.name),
      expenseKind: expense.kind.name,
      plannedSatang: expense.planned.satang,
      actualSatang: Value(expense.actual?.satang),
      categoryId: expense.categoryId,
      subcategoryId: Value(expense.subcategoryId),
      dueOn: Value(expense.dueOn?.toString()),
      paidOn: Value(expense.paidOn?.toString()),
      isOverride: Value(expense.isOverride),
      isCancelled: Value(expense.isCancelled),
      installmentNumber: Value(expense.installmentNumber),
      installmentCount: Value(expense.installmentCount),
      notes: Value(expense.notes),
    );
    if (expense.id == null) return _db.into(_db.expenseEntries).insert(values);
    _requireOne(
      await (_db.update(
        _db.expenseEntries,
      )..where((row) => row.id.equals(expense.id!))).write(values),
      expense.id!,
    );
    return expense.id!;
  }

  @override
  Future<ExpenseRecord?> getById(int id) async {
    final row = await (_db.select(
      _db.expenseEntries,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  SimpleSelectStatement<ExpenseEntries, DbExpenseEntry> _month(
    YearMonth month,
  ) => _db.select(_db.expenseEntries)
    ..where((row) => row.month.equals(month.toString()))
    ..orderBy([(row) => OrderingTerm.asc(row.id)]);

  @override
  Future<List<ExpenseRecord>> getForMonth(YearMonth month) async =>
      (await _month(month).get()).map(_map).toList();

  @override
  Future<List<ExpenseRecord>> getForTemplate(int templateId) async =>
      (await (_db.select(_db.expenseEntries)
                ..where((row) => row.sourceTemplateId.equals(templateId))
                ..orderBy([(row) => OrderingTerm.asc(row.month)]))
              .get())
          .map(_map)
          .toList();

  @override
  Stream<List<ExpenseRecord>> watchForMonth(YearMonth month) =>
      _month(month).watch().map((rows) => rows.map(_map).toList());

  @override
  Future<void> delete(int id) async {
    _requireOne(
      await (_db.delete(
        _db.expenseEntries,
      )..where((row) => row.id.equals(id))).go(),
      id,
    );
  }
}

final class DriftIncomeRepository implements IncomeRepository {
  DriftIncomeRepository(this._db);
  final AppDatabase _db;

  IncomeRecord _map(DbIncomeEntry row) => IncomeRecord(
    id: row.id,
    sourceTemplateId: row.sourceTemplateId,
    sourceVersionId: row.sourceVersionId,
    month: YearMonth.parse(row.month),
    name: row.name,
    amount: Money.fromSatang(row.amountSatang),
    receivedOn: row.receivedOn == null
        ? null
        : LocalDate.parse(row.receivedOn!),
    isOverride: row.isOverride,
    isCancelled: row.isCancelled,
    notes: row.notes,
  );

  @override
  Future<int> save(IncomeRecord income) async {
    final values = IncomeEntriesCompanion.insert(
      sourceTemplateId: Value(income.sourceTemplateId),
      sourceVersionId: Value(income.sourceVersionId),
      month: income.month.toString(),
      name: _name(income.name),
      amountSatang: income.amount.satang,
      receivedOn: Value(income.receivedOn?.toString()),
      isOverride: Value(income.isOverride),
      isCancelled: Value(income.isCancelled),
      notes: Value(income.notes),
    );
    if (income.id == null) return _db.into(_db.incomeEntries).insert(values);
    _requireOne(
      await (_db.update(
        _db.incomeEntries,
      )..where((row) => row.id.equals(income.id!))).write(values),
      income.id!,
    );
    return income.id!;
  }

  @override
  Future<IncomeRecord?> getById(int id) async {
    final row = await (_db.select(
      _db.incomeEntries,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  SimpleSelectStatement<IncomeEntries, DbIncomeEntry> _month(YearMonth month) =>
      _db.select(_db.incomeEntries)
        ..where((row) => row.month.equals(month.toString()))
        ..orderBy([(row) => OrderingTerm.asc(row.id)]);

  @override
  Future<List<IncomeRecord>> getForMonth(YearMonth month) async =>
      (await _month(month).get()).map(_map).toList();

  @override
  Future<List<IncomeRecord>> getForTemplate(int templateId) async =>
      (await (_db.select(_db.incomeEntries)
                ..where((row) => row.sourceTemplateId.equals(templateId))
                ..orderBy([(row) => OrderingTerm.asc(row.month)]))
              .get())
          .map(_map)
          .toList();

  @override
  Stream<List<IncomeRecord>> watchForMonth(YearMonth month) =>
      _month(month).watch().map((rows) => rows.map(_map).toList());

  @override
  Future<void> delete(int id) async {
    _requireOne(
      await (_db.delete(
        _db.incomeEntries,
      )..where((row) => row.id.equals(id))).go(),
      id,
    );
  }
}

final class DriftUnitOfWork implements UnitOfWork {
  DriftUnitOfWork(this._db);
  final AppDatabase _db;

  @override
  Future<T> run<T>(Future<T> Function() body) => _db.transaction(body);
}
