// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class Categories extends Table with TableInfo<Categories, DbCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Categories(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(name)) > 0)',
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  late final GeneratedColumn<int> parentId = GeneratedColumn<int>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'REFERENCES categories(id)ON DELETE RESTRICT',
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, parentId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, parentId},
  ];
  @override
  DbCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_id'],
      ),
    );
  }

  @override
  Categories createAlias(String alias) {
    return Categories(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE(id, parent_id)'];
  @override
  bool get dontWriteConstraints => true;
}

class DbCategory extends DataClass implements Insertable<DbCategory> {
  final int id;
  final String name;
  final int? parentId;
  const DbCategory({required this.id, required this.name, this.parentId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<int>(parentId);
    }
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
    );
  }

  factory DbCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbCategory(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      parentId: serializer.fromJson<int?>(json['parent_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'parent_id': serializer.toJson<int?>(parentId),
    };
  }

  DbCategory copyWith({
    int? id,
    String? name,
    Value<int?> parentId = const Value.absent(),
  }) => DbCategory(
    id: id ?? this.id,
    name: name ?? this.name,
    parentId: parentId.present ? parentId.value : this.parentId,
  );
  DbCategory copyWithCompanion(CategoriesCompanion data) {
    return DbCategory(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbCategory(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, parentId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbCategory &&
          other.id == this.id &&
          other.name == this.name &&
          other.parentId == this.parentId);
}

class CategoriesCompanion extends UpdateCompanion<DbCategory> {
  final Value<int> id;
  final Value<String> name;
  final Value<int?> parentId;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.parentId = const Value.absent(),
  });
  CategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.parentId = const Value.absent(),
  }) : name = Value(name);
  static Insertable<DbCategory> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? parentId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (parentId != null) 'parent_id': parentId,
    });
  }

  CategoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int?>? parentId,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      parentId: parentId ?? this.parentId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<int>(parentId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('parentId: $parentId')
          ..write(')'))
        .toString();
  }
}

class IncomeItems extends Table with TableInfo<IncomeItems, DbIncomeItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  IncomeItems(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(name)) > 0)',
  );
  static const VerificationMeta _amountSatangMeta = const VerificationMeta(
    'amountSatang',
  );
  late final GeneratedColumn<int> amountSatang = GeneratedColumn<int>(
    'amount_satang',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (typeof(amount_satang) = \'integer\' AND amount_satang >= 0)',
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, amountSatang, notes];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'income_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbIncomeItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('amount_satang')) {
      context.handle(
        _amountSatangMeta,
        amountSatang.isAcceptableOrUnknown(
          data['amount_satang']!,
          _amountSatangMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountSatangMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DbIncomeItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbIncomeItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      amountSatang: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_satang'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
    );
  }

  @override
  IncomeItems createAlias(String alias) {
    return IncomeItems(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class DbIncomeItem extends DataClass implements Insertable<DbIncomeItem> {
  final int id;
  final String name;
  final int amountSatang;
  final String notes;
  const DbIncomeItem({
    required this.id,
    required this.name,
    required this.amountSatang,
    required this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['amount_satang'] = Variable<int>(amountSatang);
    map['notes'] = Variable<String>(notes);
    return map;
  }

  IncomeItemsCompanion toCompanion(bool nullToAbsent) {
    return IncomeItemsCompanion(
      id: Value(id),
      name: Value(name),
      amountSatang: Value(amountSatang),
      notes: Value(notes),
    );
  }

  factory DbIncomeItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbIncomeItem(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      amountSatang: serializer.fromJson<int>(json['amount_satang']),
      notes: serializer.fromJson<String>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'amount_satang': serializer.toJson<int>(amountSatang),
      'notes': serializer.toJson<String>(notes),
    };
  }

  DbIncomeItem copyWith({
    int? id,
    String? name,
    int? amountSatang,
    String? notes,
  }) => DbIncomeItem(
    id: id ?? this.id,
    name: name ?? this.name,
    amountSatang: amountSatang ?? this.amountSatang,
    notes: notes ?? this.notes,
  );
  DbIncomeItem copyWithCompanion(IncomeItemsCompanion data) {
    return DbIncomeItem(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      amountSatang: data.amountSatang.present
          ? data.amountSatang.value
          : this.amountSatang,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbIncomeItem(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amountSatang: $amountSatang, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, amountSatang, notes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbIncomeItem &&
          other.id == this.id &&
          other.name == this.name &&
          other.amountSatang == this.amountSatang &&
          other.notes == this.notes);
}

class IncomeItemsCompanion extends UpdateCompanion<DbIncomeItem> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> amountSatang;
  final Value<String> notes;
  const IncomeItemsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.amountSatang = const Value.absent(),
    this.notes = const Value.absent(),
  });
  IncomeItemsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int amountSatang,
    this.notes = const Value.absent(),
  }) : name = Value(name),
       amountSatang = Value(amountSatang);
  static Insertable<DbIncomeItem> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? amountSatang,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (amountSatang != null) 'amount_satang': amountSatang,
      if (notes != null) 'notes': notes,
    });
  }

  IncomeItemsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? amountSatang,
    Value<String>? notes,
  }) {
    return IncomeItemsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      amountSatang: amountSatang ?? this.amountSatang,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amountSatang.present) {
      map['amount_satang'] = Variable<int>(amountSatang.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IncomeItemsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amountSatang: $amountSatang, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class ExpenseItems extends Table with TableInfo<ExpenseItems, DbExpenseItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ExpenseItems(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(trim(name)) > 0)',
  );
  static const VerificationMeta _amountSatangMeta = const VerificationMeta(
    'amountSatang',
  );
  late final GeneratedColumn<int> amountSatang = GeneratedColumn<int>(
    'amount_satang',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (typeof(amount_satang) = \'integer\' AND amount_satang >= 0)',
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (type IN (\'regular\', \'installment\'))',
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES categories(id)ON DELETE RESTRICT',
  );
  static const VerificationMeta _subcategoryIdMeta = const VerificationMeta(
    'subcategoryId',
  );
  late final GeneratedColumn<int> subcategoryId = GeneratedColumn<int>(
    'subcategory_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _monthsRemainingMeta = const VerificationMeta(
    'monthsRemaining',
  );
  late final GeneratedColumn<int> monthsRemaining = GeneratedColumn<int>(
    'months_remaining',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    amountSatang,
    type,
    categoryId,
    subcategoryId,
    monthsRemaining,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expense_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbExpenseItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('amount_satang')) {
      context.handle(
        _amountSatangMeta,
        amountSatang.isAcceptableOrUnknown(
          data['amount_satang']!,
          _amountSatangMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountSatangMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('subcategory_id')) {
      context.handle(
        _subcategoryIdMeta,
        subcategoryId.isAcceptableOrUnknown(
          data['subcategory_id']!,
          _subcategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('months_remaining')) {
      context.handle(
        _monthsRemainingMeta,
        monthsRemaining.isAcceptableOrUnknown(
          data['months_remaining']!,
          _monthsRemainingMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DbExpenseItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbExpenseItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      amountSatang: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_satang'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      )!,
      subcategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subcategory_id'],
      ),
      monthsRemaining: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}months_remaining'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
    );
  }

  @override
  ExpenseItems createAlias(String alias) {
    return ExpenseItems(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(subcategory_id, category_id)REFERENCES categories(id, parent_id)ON DELETE RESTRICT',
    'CHECK((type = \'regular\' AND months_remaining IS NULL)OR(type = \'installment\' AND months_remaining IS NOT NULL AND typeof(months_remaining) = \'integer\' AND months_remaining >= 0))',
    'CHECK(type = \'regular\' OR months_remaining = 0 OR amount_satang <= 9223372036854775807 / months_remaining)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class DbExpenseItem extends DataClass implements Insertable<DbExpenseItem> {
  final int id;
  final String name;
  final int amountSatang;
  final String type;
  final int categoryId;
  final int? subcategoryId;
  final int? monthsRemaining;
  final String notes;
  const DbExpenseItem({
    required this.id,
    required this.name,
    required this.amountSatang,
    required this.type,
    required this.categoryId,
    this.subcategoryId,
    this.monthsRemaining,
    required this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['amount_satang'] = Variable<int>(amountSatang);
    map['type'] = Variable<String>(type);
    map['category_id'] = Variable<int>(categoryId);
    if (!nullToAbsent || subcategoryId != null) {
      map['subcategory_id'] = Variable<int>(subcategoryId);
    }
    if (!nullToAbsent || monthsRemaining != null) {
      map['months_remaining'] = Variable<int>(monthsRemaining);
    }
    map['notes'] = Variable<String>(notes);
    return map;
  }

  ExpenseItemsCompanion toCompanion(bool nullToAbsent) {
    return ExpenseItemsCompanion(
      id: Value(id),
      name: Value(name),
      amountSatang: Value(amountSatang),
      type: Value(type),
      categoryId: Value(categoryId),
      subcategoryId: subcategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(subcategoryId),
      monthsRemaining: monthsRemaining == null && nullToAbsent
          ? const Value.absent()
          : Value(monthsRemaining),
      notes: Value(notes),
    );
  }

  factory DbExpenseItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbExpenseItem(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      amountSatang: serializer.fromJson<int>(json['amount_satang']),
      type: serializer.fromJson<String>(json['type']),
      categoryId: serializer.fromJson<int>(json['category_id']),
      subcategoryId: serializer.fromJson<int?>(json['subcategory_id']),
      monthsRemaining: serializer.fromJson<int?>(json['months_remaining']),
      notes: serializer.fromJson<String>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'amount_satang': serializer.toJson<int>(amountSatang),
      'type': serializer.toJson<String>(type),
      'category_id': serializer.toJson<int>(categoryId),
      'subcategory_id': serializer.toJson<int?>(subcategoryId),
      'months_remaining': serializer.toJson<int?>(monthsRemaining),
      'notes': serializer.toJson<String>(notes),
    };
  }

  DbExpenseItem copyWith({
    int? id,
    String? name,
    int? amountSatang,
    String? type,
    int? categoryId,
    Value<int?> subcategoryId = const Value.absent(),
    Value<int?> monthsRemaining = const Value.absent(),
    String? notes,
  }) => DbExpenseItem(
    id: id ?? this.id,
    name: name ?? this.name,
    amountSatang: amountSatang ?? this.amountSatang,
    type: type ?? this.type,
    categoryId: categoryId ?? this.categoryId,
    subcategoryId: subcategoryId.present
        ? subcategoryId.value
        : this.subcategoryId,
    monthsRemaining: monthsRemaining.present
        ? monthsRemaining.value
        : this.monthsRemaining,
    notes: notes ?? this.notes,
  );
  DbExpenseItem copyWithCompanion(ExpenseItemsCompanion data) {
    return DbExpenseItem(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      amountSatang: data.amountSatang.present
          ? data.amountSatang.value
          : this.amountSatang,
      type: data.type.present ? data.type.value : this.type,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      subcategoryId: data.subcategoryId.present
          ? data.subcategoryId.value
          : this.subcategoryId,
      monthsRemaining: data.monthsRemaining.present
          ? data.monthsRemaining.value
          : this.monthsRemaining,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbExpenseItem(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amountSatang: $amountSatang, ')
          ..write('type: $type, ')
          ..write('categoryId: $categoryId, ')
          ..write('subcategoryId: $subcategoryId, ')
          ..write('monthsRemaining: $monthsRemaining, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    amountSatang,
    type,
    categoryId,
    subcategoryId,
    monthsRemaining,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbExpenseItem &&
          other.id == this.id &&
          other.name == this.name &&
          other.amountSatang == this.amountSatang &&
          other.type == this.type &&
          other.categoryId == this.categoryId &&
          other.subcategoryId == this.subcategoryId &&
          other.monthsRemaining == this.monthsRemaining &&
          other.notes == this.notes);
}

class ExpenseItemsCompanion extends UpdateCompanion<DbExpenseItem> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> amountSatang;
  final Value<String> type;
  final Value<int> categoryId;
  final Value<int?> subcategoryId;
  final Value<int?> monthsRemaining;
  final Value<String> notes;
  const ExpenseItemsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.amountSatang = const Value.absent(),
    this.type = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.subcategoryId = const Value.absent(),
    this.monthsRemaining = const Value.absent(),
    this.notes = const Value.absent(),
  });
  ExpenseItemsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int amountSatang,
    required String type,
    required int categoryId,
    this.subcategoryId = const Value.absent(),
    this.monthsRemaining = const Value.absent(),
    this.notes = const Value.absent(),
  }) : name = Value(name),
       amountSatang = Value(amountSatang),
       type = Value(type),
       categoryId = Value(categoryId);
  static Insertable<DbExpenseItem> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? amountSatang,
    Expression<String>? type,
    Expression<int>? categoryId,
    Expression<int>? subcategoryId,
    Expression<int>? monthsRemaining,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (amountSatang != null) 'amount_satang': amountSatang,
      if (type != null) 'type': type,
      if (categoryId != null) 'category_id': categoryId,
      if (subcategoryId != null) 'subcategory_id': subcategoryId,
      if (monthsRemaining != null) 'months_remaining': monthsRemaining,
      if (notes != null) 'notes': notes,
    });
  }

  ExpenseItemsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? amountSatang,
    Value<String>? type,
    Value<int>? categoryId,
    Value<int?>? subcategoryId,
    Value<int?>? monthsRemaining,
    Value<String>? notes,
  }) {
    return ExpenseItemsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      amountSatang: amountSatang ?? this.amountSatang,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      monthsRemaining: monthsRemaining ?? this.monthsRemaining,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amountSatang.present) {
      map['amount_satang'] = Variable<int>(amountSatang.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (subcategoryId.present) {
      map['subcategory_id'] = Variable<int>(subcategoryId.value);
    }
    if (monthsRemaining.present) {
      map['months_remaining'] = Variable<int>(monthsRemaining.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpenseItemsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('amountSatang: $amountSatang, ')
          ..write('type: $type, ')
          ..write('categoryId: $categoryId, ')
          ..write('subcategoryId: $subcategoryId, ')
          ..write('monthsRemaining: $monthsRemaining, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class WorksheetInitialization extends Table
    with TableInfo<WorksheetInitialization, DbWorksheetInitialization> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorksheetInitialization(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL PRIMARY KEY CHECK (id = 1)',
  );
  @override
  List<GeneratedColumn> get $columns => [id];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'worksheet_initialization';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbWorksheetInitialization> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DbWorksheetInitialization map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbWorksheetInitialization(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
    );
  }

  @override
  WorksheetInitialization createAlias(String alias) {
    return WorksheetInitialization(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class DbWorksheetInitialization extends DataClass
    implements Insertable<DbWorksheetInitialization> {
  final int id;
  const DbWorksheetInitialization({required this.id});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    return map;
  }

  WorksheetInitializationCompanion toCompanion(bool nullToAbsent) {
    return WorksheetInitializationCompanion(id: Value(id));
  }

  factory DbWorksheetInitialization.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbWorksheetInitialization(id: serializer.fromJson<int>(json['id']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'id': serializer.toJson<int>(id)};
  }

  DbWorksheetInitialization copyWith({int? id}) =>
      DbWorksheetInitialization(id: id ?? this.id);
  DbWorksheetInitialization copyWithCompanion(
    WorksheetInitializationCompanion data,
  ) {
    return DbWorksheetInitialization(
      id: data.id.present ? data.id.value : this.id,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbWorksheetInitialization(')
          ..write('id: $id')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => id.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbWorksheetInitialization && other.id == this.id);
}

class WorksheetInitializationCompanion
    extends UpdateCompanion<DbWorksheetInitialization> {
  final Value<int> id;
  const WorksheetInitializationCompanion({this.id = const Value.absent()});
  WorksheetInitializationCompanion.insert({this.id = const Value.absent()});
  static Insertable<DbWorksheetInitialization> custom({Expression<int>? id}) {
    return RawValuesInsertable({if (id != null) 'id': id});
  }

  WorksheetInitializationCompanion copyWith({Value<int>? id}) {
    return WorksheetInitializationCompanion(id: id ?? this.id);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorksheetInitializationCompanion(')
          ..write('id: $id')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  late final Categories categories = Categories(this);
  late final IncomeItems incomeItems = IncomeItems(this);
  late final ExpenseItems expenseItems = ExpenseItems(this);
  late final WorksheetInitialization worksheetInitialization =
      WorksheetInitialization(this);
  late final Trigger categoryParentRoot = Trigger(
    'CREATE TRIGGER category_parent_root BEFORE INSERT ON categories WHEN NEW.parent_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.parent_id AND parent_id IS NULL) BEGIN SELECT RAISE (ABORT, \'category parent must be a root\');END',
    'category_parent_root',
  );
  late final Trigger categoryParentImmutable = Trigger(
    'CREATE TRIGGER category_parent_immutable BEFORE UPDATE OF parent_id ON categories WHEN NEW.parent_id IS NOT OLD.parent_id BEGIN SELECT RAISE (ABORT, \'category ownership cannot change\');END',
    'category_parent_immutable',
  );
  late final Trigger expenseRootInsert = Trigger(
    'CREATE TRIGGER expense_root_insert BEFORE INSERT ON expense_items WHEN NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id AND parent_id IS NULL) BEGIN SELECT RAISE (ABORT, \'expense category must be a root\');END',
    'expense_root_insert',
  );
  late final Trigger expenseRootUpdate = Trigger(
    'CREATE TRIGGER expense_root_update BEFORE UPDATE ON expense_items WHEN NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id AND parent_id IS NULL) BEGIN SELECT RAISE (ABORT, \'expense category must be a root\');END',
    'expense_root_update',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    categories,
    incomeItems,
    expenseItems,
    worksheetInitialization,
    categoryParentRoot,
    categoryParentImmutable,
    expenseRootInsert,
    expenseRootUpdate,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'categories',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'categories',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'expense_items',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'expense_items',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [],
    ),
  ]);
}
