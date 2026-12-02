import 'local_date.dart';
import 'money.dart';
import 'year_month.dart';

enum EntryKind { income, expense }

enum ExpenseKind { fixed, variable, installment }

final class CategoryRecord {
  const CategoryRecord({required this.id, required this.name, this.parentId});

  final int id;
  final String name;
  final int? parentId;

  bool get isRoot => parentId == null;
}

final class PlanTemplate {
  const PlanTemplate({required this.id, required this.kind, this.stoppedFrom});

  final int id;
  final EntryKind kind;
  final YearMonth? stoppedFrom;
}

/// An effective interval [fromMonth, untilMonth). Superseded rows remain stored
/// so historical occurrences can keep their original source version.
final class PlanVersion {
  const PlanVersion({
    this.id,
    required this.templateId,
    required this.kind,
    required this.fromMonth,
    this.untilMonth,
    this.isSuperseded = false,
    required this.name,
    required this.amount,
    this.expenseKind,
    this.categoryId,
    this.subcategoryId,
    this.dueDay,
    this.installmentCount,
    this.notes = '',
  });

  final int? id;
  final int templateId;
  final EntryKind kind;
  final YearMonth fromMonth;
  final YearMonth? untilMonth;
  final bool isSuperseded;
  final String name;
  final Money amount;
  final ExpenseKind? expenseKind;
  final int? categoryId;
  final int? subcategoryId;
  final int? dueDay;
  final int? installmentCount;
  final String notes;
}

/// Null id means a new record; persisted records always have an id.
/// Includes cancellations: callers must not treat tombstones as obligations.
final class ExpenseRecord {
  const ExpenseRecord({
    this.id,
    this.sourceTemplateId,
    this.sourceVersionId,
    required this.month,
    required this.name,
    required this.kind,
    required this.planned,
    this.actual,
    required this.categoryId,
    this.subcategoryId,
    this.dueOn,
    this.paidOn,
    this.isOverride = false,
    this.isCancelled = false,
    this.installmentNumber,
    this.installmentCount,
    this.notes = '',
  });

  final int? id;
  final int? sourceTemplateId;
  final int? sourceVersionId;
  final YearMonth month;
  final String name;
  final ExpenseKind kind;
  final Money planned;
  final Money? actual;
  final int categoryId;
  final int? subcategoryId;
  final LocalDate? dueOn;
  final LocalDate? paidOn;
  final bool isOverride;
  final bool isCancelled;
  final int? installmentNumber;
  final int? installmentCount;
  final String notes;

  bool get isPaid => paidOn != null;
  bool get isEstimate => kind == ExpenseKind.variable && actual == null;
  Money get effectiveAmount => actual ?? planned;
}

final class IncomeRecord {
  const IncomeRecord({
    this.id,
    this.sourceTemplateId,
    this.sourceVersionId,
    required this.month,
    required this.name,
    required this.amount,
    this.receivedOn,
    this.isOverride = false,
    this.isCancelled = false,
    this.notes = '',
  });

  final int? id;
  final int? sourceTemplateId;
  final int? sourceVersionId;
  final YearMonth month;
  final String name;
  final Money amount;
  final LocalDate? receivedOn;
  final bool isOverride;
  final bool isCancelled;
  final String notes;
}

abstract interface class CategoryRepository {
  Future<int> create(String name, {int? parentId});
  Future<List<CategoryRecord>> getAll();
  Stream<List<CategoryRecord>> watchAll();
  Future<void> rename(int id, String name);
  Future<void> delete(int id);
}

/// A category is still referenced by children, versions or monthly snapshots.
final class CategoryInUse implements Exception {
  const CategoryInUse();
}

abstract interface class RecurringRepository {
  Future<int> createTemplate(EntryKind kind);
  Future<PlanTemplate?> getTemplate(int id);
  Future<List<PlanTemplate>> getTemplates();
  Future<void> setStoppedFrom(int id, YearMonth? month);
  Future<int> saveVersion(PlanVersion version);
  Future<List<PlanVersion>> getVersions(int templateId);
}

abstract interface class ExpenseRepository {
  Future<int> save(ExpenseRecord expense);
  Future<ExpenseRecord?> getById(int id);
  Future<List<ExpenseRecord>> getForMonth(YearMonth month);
  Future<List<ExpenseRecord>> getForTemplate(int templateId);
  Stream<List<ExpenseRecord>> watchForMonth(YearMonth month);
  Future<void> delete(int id);
}

abstract interface class IncomeRepository {
  Future<int> save(IncomeRecord income);
  Future<IncomeRecord?> getById(int id);
  Future<List<IncomeRecord>> getForMonth(YearMonth month);
  Future<List<IncomeRecord>> getForTemplate(int templateId);
  Stream<List<IncomeRecord>> watchForMonth(YearMonth month);
  Future<void> delete(int id);
}

/// All repositories participating in a unit of work must share one database.
abstract interface class UnitOfWork {
  Future<T> run<T>(Future<T> Function() body);
}
