import '../../../core/domain/financial_records.dart';
import '../domain/category_rules.dart';

final class CategoryService {
  CategoryService(this._repository, this._work);
  final CategoryRepository _repository;
  final UnitOfWork _work;

  String _name(String name) {
    if (categoryNameError(name) != null) {
      throw const CategoryFailure(CategoryFailureCode.nameRequired);
    }
    return name.trim();
  }

  Future<int> create(String name, {int? parentId}) async {
    final validName = _name(name);
    return _work.run(() async {
      if (parentId != null &&
          !(await _repository.getAll()).any(
            (row) => row.id == parentId && row.isRoot,
          )) {
        throw const CategoryFailure(CategoryFailureCode.parentMustBeRoot);
      }
      return _repository.create(validName, parentId: parentId);
    });
  }

  Future<void> _existing(int id) async {
    if (!(await _repository.getAll()).any((row) => row.id == id)) {
      throw const CategoryFailure(CategoryFailureCode.notFound);
    }
  }

  Future<void> rename(int id, String name) async {
    final validName = _name(name);
    await _work.run(() async {
      await _existing(id);
      await _repository.rename(id, validName);
    });
  }

  Future<void> delete(int id) => _work.run(() async {
    await _existing(id);
    await _repository.delete(id);
  });
}
