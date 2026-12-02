import '../../../core/domain/financial_records.dart';

String? categoryNameError(String? value) =>
    value == null || value.trim().isEmpty ? 'กรอกชื่อหมวด' : null;

enum CategoryFailureCode { nameRequired, parentMustBeRoot, notFound }

final class CategoryFailure implements Exception {
  const CategoryFailure(this.code);
  final CategoryFailureCode code;

  String get message => switch (code) {
    CategoryFailureCode.nameRequired => 'กรอกชื่อหมวด',
    CategoryFailureCode.parentMustBeRoot =>
      'เลือกหมวดใหญ่ที่มีอยู่ก่อนเพิ่มหมวดย่อย',
    CategoryFailureCode.notFound => 'ไม่พบหมวดนี้ กรุณาโหลดรายการใหม่',
  };
}

String categoryFailureMessage(Object error, String fallback) => switch (error) {
  CategoryInUse() =>
    'หมวดนี้ยังมีหมวดย่อยหรือรายการอ้างอิงอยู่ กรุณาจัดการรายการอ้างอิงก่อนลบ',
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
      : 'เลือกหมวดใหญ่ให้ถูกต้อง';

  String? childError(List<CategoryRecord> categories) =>
      subcategoryId == null ||
          categories.any(
            (row) =>
                row.id == subcategoryId &&
                row.parentId == categoryId &&
                !row.isRoot,
          )
      ? null
      : 'เลือกหมวดย่อยภายใต้หมวดใหญ่ที่เลือก';
}
