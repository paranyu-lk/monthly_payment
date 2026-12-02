import '../../../core/domain/financial_records.dart';

String? categoryNameError(String? value) =>
    value == null || value.trim().isEmpty ? 'Enter a category name.' : null;

enum CategoryFailureCode { nameRequired, parentMustBeRoot, notFound }

final class CategoryFailure implements Exception {
  const CategoryFailure(this.code);
  final CategoryFailureCode code;

  String get message => switch (code) {
    CategoryFailureCode.nameRequired => 'Enter a category name.',
    CategoryFailureCode.parentMustBeRoot =>
      'Choose an existing main category before adding a subcategory.',
    CategoryFailureCode.notFound =>
      'Category not found. Return to the list and select it again.',
  };
}

String categoryFailureMessage(Object error, String fallback) => switch (error) {
  CategoryInUse() => 'This category has subcategories or linked items. Remove those references before deleting it.',
  CategoryFailure() => error.message,
  _ => fallback,
};

/// Controlled form value. Changing roots always clears the previous child.
final class CategorySelection {
  const CategorySelection({this.categoryId, this.subcategoryId});
  final int? categoryId;
  final int? subcategoryId;

  CategorySelection withCategory(int? id) => CategorySelection(
    categoryId: id,
    subcategoryId: id == categoryId ? subcategoryId : null,
  );

  CategorySelection withSubcategory(int? id) =>
      CategorySelection(categoryId: categoryId, subcategoryId: id);

  String? rootError(List<CategoryRecord> categories) =>
      categories.any((row) => row.id == categoryId && row.isRoot)
      ? null
      : 'Choose a valid main category.';

  String? childError(List<CategoryRecord> categories) =>
      subcategoryId == null ||
          categories.any(
            (row) =>
                row.id == subcategoryId &&
                row.parentId == categoryId &&
                !row.isRoot,
          )
      ? null
      : 'Choose a matching subcategory.';
}
