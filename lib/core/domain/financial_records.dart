import 'money.dart';

final class CategoryRecord {
  const CategoryRecord({required this.id, required this.name, this.parentId});
  final int id;
  final String name;
  final int? parentId;
  bool get isRoot => parentId == null;
}

enum ExpenseType { regular, installment }

String _name(String value) {
  final name = value.trim();
  if (name.isEmpty) throw ArgumentError('Enter an item name.');
  return name;
}

void _amount(Money value) {
  if (value.satang < 0) throw ArgumentError('Enter a non-negative amount.');
}

int parseRemainingMonths(String text) {
  final value = text.trim();
  if (!RegExp(r'^\d+$').hasMatch(value)) {
    throw FormatException('Enter a non-negative whole number of months.', text);
  }
  final count = BigInt.parse(value);
  if (count > BigInt.from(9223372036854775807)) {
    throw FormatException(
      'Months remaining exceeds the supported range.',
      text,
    );
  }
  return count.toInt();
}

final class IncomeItem {
  IncomeItem({
    this.id,
    required String name,
    required this.amount,
    this.notes = '',
  }) : name = _name(name) {
    _amount(amount);
  }
  final int? id;
  final String name;
  final Money amount;
  final String notes;
}

final class ExpenseItem {
  ExpenseItem({
    this.id,
    required String name,
    required this.amount,
    required this.type,
    required this.categoryId,
    this.subcategoryId,
    this.monthsRemaining,
    this.notes = '',
  }) : name = _name(name) {
    _amount(amount);
    if (categoryId <= 0 || (subcategoryId != null && subcategoryId! <= 0)) {
      throw ArgumentError('Choose valid category identifiers.');
    }
    if (type == ExpenseType.regular
        ? monthsRemaining != null
        : monthsRemaining == null || monthsRemaining! < 0) {
      throw ArgumentError(
        'Installments require whole months remaining; Regular has no remaining count.',
      );
    }
    // Validate the informational amount too, even if monthly totals would fit.
    if (type == ExpenseType.installment) amount * monthsRemaining!;
  }
  final int? id;
  final String name;
  final Money amount;
  final ExpenseType type;
  final int categoryId;
  final int? subcategoryId;
  final int? monthsRemaining;
  final String notes;
  bool get isCompleted =>
      type == ExpenseType.installment && monthsRemaining == 0;
  Money get contribution => isCompleted ? Money.zero : amount;
  Money? get remainingAmount =>
      type == ExpenseType.installment ? amount * monthsRemaining! : null;
}

abstract interface class CategoryRepository {
  Future<int> create(String name, {int? parentId});
  Future<List<CategoryRecord>> getAll();
  Stream<List<CategoryRecord>> watchAll();
  Future<void> rename(int id, String name);
  Future<void> delete(int id);
}

final class CategoryInUse implements Exception {
  const CategoryInUse();
}

final class MissingRecord extends StateError {
  MissingRecord(int id) : super('Record $id does not exist.');
}

abstract interface class ExpenseRepository {
  Future<int> save(ExpenseItem item);
  Future<ExpenseItem?> getById(int id);
  Future<List<ExpenseItem>> getAll();
  Stream<List<ExpenseItem>> watchAll();
  Future<void> delete(int id);
}

abstract interface class IncomeRepository {
  Future<int> save(IncomeItem item);
  Future<IncomeItem?> getById(int id);
  Future<List<IncomeItem>> getAll();
  Stream<List<IncomeItem>> watchAll();
  Future<void> delete(int id);
}

/// Participating repositories share one worksheet database.
abstract interface class UnitOfWork {
  Future<T> run<T>(Future<T> Function() body);
}
