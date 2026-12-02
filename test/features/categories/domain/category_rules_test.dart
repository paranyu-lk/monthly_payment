import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_payment/core/domain/financial_records.dart';
import 'package:monthly_payment/features/categories/domain/category_rules.dart';

void main() {
  const categories = [
    CategoryRecord(id: 1, name: 'อาหาร'),
    CategoryRecord(id: 2, name: 'ทั่วไป', parentId: 1),
    CategoryRecord(id: 3, name: 'บ้าน'),
    CategoryRecord(id: 4, name: 'บิล', parentId: 3),
  ];

  test('AC25 name validation distinguishes blank input and preserves valid Thai names', () {
    for (final value in [null, '', '  ', '\t\n']) {
      expect(categoryNameError(value), 'Enter a category name.');
    }
    expect(categoryNameError(' อาหาร 🍜 '), isNull);
  });

  test('AC25 required root cannot be missing, stale or a subcategory', () {
    for (final id in [null, 999, 2]) {
      expect(
        CategorySelection(categoryId: id).rootError(categories),
        isNotNull,
      );
    }
    expect(
      const CategorySelection(categoryId: 1).rootError(categories),
      isNull,
    );
  });

  test('AC04 / RG14 optional child must belong to selected root', () {
    expect(
      const CategorySelection(categoryId: 1).childError(categories),
      isNull,
    );
    expect(
      const CategorySelection(
        categoryId: 1,
        subcategoryId: 2,
      ).childError(categories),
      isNull,
    );
    for (final selection in [
      const CategorySelection(categoryId: 1, subcategoryId: 4),
      const CategorySelection(categoryId: 1, subcategoryId: 1),
      const CategorySelection(categoryId: 1, subcategoryId: 999),
      const CategorySelection(subcategoryId: 2),
    ]) {
      expect(selection.childError(categories), isNotNull);
    }
  });

  test('RG14 changing root clears child; same root preserves it and optional child can clear', () {
    const current = CategorySelection(categoryId: 1, subcategoryId: 2);
    expect(current.withCategory(1).subcategoryId, 2);
    final changed = current.withCategory(3);
    expect(changed.categoryId, 3);
    expect(changed.subcategoryId, isNull);
    expect(current.withCategory(null).categoryId, isNull);
    expect(current.withCategory(null).subcategoryId, isNull);
    expect(changed.withSubcategory(4).subcategoryId, 4);
    expect(current.withSubcategory(null).subcategoryId, isNull);
    expect(current.withSubcategory(null).categoryId, 1);
  });

  test('AC26 typed errors give actionable messages without SQL details', () {
    for (final code in CategoryFailureCode.values) {
      final error = CategoryFailure(code);
      expect(categoryFailureMessage(error, 'fallback'), error.message);
      expect(error.message, isNotEmpty);
    }
    expect(
      categoryFailureMessage(const CategoryInUse(), 'fallback'),
      contains('references'),
    );
    expect(
      categoryFailureMessage(StateError('private SQL details'), 'Try again'),
      'Try again',
    );
  });
}
