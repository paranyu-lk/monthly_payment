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

class PlanTemplates extends Table
    with TableInfo<PlanTemplates, DbPlanTemplate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  PlanTemplates(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (kind IN (\'income\', \'expense\'))',
  );
  static const VerificationMeta _stoppedFromMeta = const VerificationMeta(
    'stoppedFrom',
  );
  late final GeneratedColumn<String> stoppedFrom = GeneratedColumn<String>(
    'stopped_from',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (stopped_from IS NULL OR(length(stopped_from) = 7 AND substr(stopped_from, 1, 4) BETWEEN \'0001\' AND \'9999\' AND strftime(\'%Y-%m\', stopped_from || \'-01\') IS stopped_from))',
  );
  @override
  List<GeneratedColumn> get $columns => [id, kind, stoppedFrom];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_templates';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbPlanTemplate> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('stopped_from')) {
      context.handle(
        _stoppedFromMeta,
        stoppedFrom.isAcceptableOrUnknown(
          data['stopped_from']!,
          _stoppedFromMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, kind},
  ];
  @override
  DbPlanTemplate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbPlanTemplate(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      stoppedFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stopped_from'],
      ),
    );
  }

  @override
  PlanTemplates createAlias(String alias) {
    return PlanTemplates(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE(id, kind)'];
  @override
  bool get dontWriteConstraints => true;
}

class DbPlanTemplate extends DataClass implements Insertable<DbPlanTemplate> {
  final int id;
  final String kind;
  final String? stoppedFrom;
  const DbPlanTemplate({
    required this.id,
    required this.kind,
    this.stoppedFrom,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || stoppedFrom != null) {
      map['stopped_from'] = Variable<String>(stoppedFrom);
    }
    return map;
  }

  PlanTemplatesCompanion toCompanion(bool nullToAbsent) {
    return PlanTemplatesCompanion(
      id: Value(id),
      kind: Value(kind),
      stoppedFrom: stoppedFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(stoppedFrom),
    );
  }

  factory DbPlanTemplate.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbPlanTemplate(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      stoppedFrom: serializer.fromJson<String?>(json['stopped_from']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'stopped_from': serializer.toJson<String?>(stoppedFrom),
    };
  }

  DbPlanTemplate copyWith({
    int? id,
    String? kind,
    Value<String?> stoppedFrom = const Value.absent(),
  }) => DbPlanTemplate(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    stoppedFrom: stoppedFrom.present ? stoppedFrom.value : this.stoppedFrom,
  );
  DbPlanTemplate copyWithCompanion(PlanTemplatesCompanion data) {
    return DbPlanTemplate(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      stoppedFrom: data.stoppedFrom.present
          ? data.stoppedFrom.value
          : this.stoppedFrom,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbPlanTemplate(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('stoppedFrom: $stoppedFrom')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, stoppedFrom);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbPlanTemplate &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.stoppedFrom == this.stoppedFrom);
}

class PlanTemplatesCompanion extends UpdateCompanion<DbPlanTemplate> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String?> stoppedFrom;
  const PlanTemplatesCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.stoppedFrom = const Value.absent(),
  });
  PlanTemplatesCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    this.stoppedFrom = const Value.absent(),
  }) : kind = Value(kind);
  static Insertable<DbPlanTemplate> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? stoppedFrom,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (stoppedFrom != null) 'stopped_from': stoppedFrom,
    });
  }

  PlanTemplatesCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String?>? stoppedFrom,
  }) {
    return PlanTemplatesCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      stoppedFrom: stoppedFrom ?? this.stoppedFrom,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (stoppedFrom.present) {
      map['stopped_from'] = Variable<String>(stoppedFrom.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanTemplatesCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('stoppedFrom: $stoppedFrom')
          ..write(')'))
        .toString();
  }
}

class PlanVersions extends Table with TableInfo<PlanVersions, DbPlanVersion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  PlanVersions(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  late final GeneratedColumn<int> templateId = GeneratedColumn<int>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (kind IN (\'income\', \'expense\'))',
  );
  static const VerificationMeta _fromMonthMeta = const VerificationMeta(
    'fromMonth',
  );
  late final GeneratedColumn<String> fromMonth = GeneratedColumn<String>(
    'from_month',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(from_month) = 7 AND substr(from_month, 1, 4) BETWEEN \'0001\' AND \'9999\' AND strftime(\'%Y-%m\', from_month || \'-01\') IS from_month)',
  );
  static const VerificationMeta _untilMonthMeta = const VerificationMeta(
    'untilMonth',
  );
  late final GeneratedColumn<String> untilMonth = GeneratedColumn<String>(
    'until_month',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (until_month IS NULL OR(length(until_month) = 7 AND substr(until_month, 1, 4) BETWEEN \'0001\' AND \'9999\' AND strftime(\'%Y-%m\', until_month || \'-01\') IS until_month))',
  );
  static const VerificationMeta _isSupersededMeta = const VerificationMeta(
    'isSuperseded',
  );
  late final GeneratedColumn<bool> isSuperseded = GeneratedColumn<bool>(
    'is_superseded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT FALSE CHECK (is_superseded IN (0, 1))',
    defaultValue: const CustomExpression('FALSE'),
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
  static const VerificationMeta _expenseKindMeta = const VerificationMeta(
    'expenseKind',
  );
  late final GeneratedColumn<String> expenseKind = GeneratedColumn<String>(
    'expense_kind',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints:
        'CHECK (expense_kind IN (\'fixed\', \'variable\', \'installment\'))',
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'REFERENCES categories(id)ON DELETE RESTRICT',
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
  static const VerificationMeta _dueDayMeta = const VerificationMeta('dueDay');
  late final GeneratedColumn<int> dueDay = GeneratedColumn<int>(
    'due_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (due_day IS NULL OR(typeof(due_day) = \'integer\' AND due_day BETWEEN 1 AND 31))',
  );
  static const VerificationMeta _installmentCountMeta = const VerificationMeta(
    'installmentCount',
  );
  late final GeneratedColumn<int> installmentCount = GeneratedColumn<int>(
    'installment_count',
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
    templateId,
    kind,
    fromMonth,
    untilMonth,
    isSuperseded,
    name,
    amountSatang,
    expenseKind,
    categoryId,
    subcategoryId,
    dueDay,
    installmentCount,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_versions';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbPlanVersion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('from_month')) {
      context.handle(
        _fromMonthMeta,
        fromMonth.isAcceptableOrUnknown(data['from_month']!, _fromMonthMeta),
      );
    } else if (isInserting) {
      context.missing(_fromMonthMeta);
    }
    if (data.containsKey('until_month')) {
      context.handle(
        _untilMonthMeta,
        untilMonth.isAcceptableOrUnknown(data['until_month']!, _untilMonthMeta),
      );
    }
    if (data.containsKey('is_superseded')) {
      context.handle(
        _isSupersededMeta,
        isSuperseded.isAcceptableOrUnknown(
          data['is_superseded']!,
          _isSupersededMeta,
        ),
      );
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
    if (data.containsKey('expense_kind')) {
      context.handle(
        _expenseKindMeta,
        expenseKind.isAcceptableOrUnknown(
          data['expense_kind']!,
          _expenseKindMeta,
        ),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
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
    if (data.containsKey('due_day')) {
      context.handle(
        _dueDayMeta,
        dueDay.isAcceptableOrUnknown(data['due_day']!, _dueDayMeta),
      );
    }
    if (data.containsKey('installment_count')) {
      context.handle(
        _installmentCountMeta,
        installmentCount.isAcceptableOrUnknown(
          data['installment_count']!,
          _installmentCountMeta,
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {id, templateId, kind},
  ];
  @override
  DbPlanVersion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbPlanVersion(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}template_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      fromMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}from_month'],
      )!,
      untilMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}until_month'],
      ),
      isSuperseded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_superseded'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      amountSatang: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_satang'],
      )!,
      expenseKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expense_kind'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      ),
      subcategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subcategory_id'],
      ),
      dueDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_day'],
      ),
      installmentCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installment_count'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
    );
  }

  @override
  PlanVersions createAlias(String alias) {
    return PlanVersions(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(template_id, kind)REFERENCES plan_templates(id, kind)ON DELETE RESTRICT',
    'FOREIGN KEY(subcategory_id, category_id)REFERENCES categories(id, parent_id)ON DELETE RESTRICT',
    'CHECK(until_month IS NULL OR until_month > from_month)',
    'CHECK((kind = \'income\' AND expense_kind IS NULL AND category_id IS NULL AND subcategory_id IS NULL AND due_day IS NULL)OR(kind = \'expense\' AND expense_kind IS NOT NULL AND category_id IS NOT NULL))',
    'CHECK((expense_kind IS \'installment\' AND installment_count IS NOT NULL AND typeof(installment_count) = \'integer\' AND installment_count > 0)OR((expense_kind IS NULL OR expense_kind != \'installment\')AND installment_count IS NULL))',
    'UNIQUE(id, template_id, kind)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class DbPlanVersion extends DataClass implements Insertable<DbPlanVersion> {
  final int id;
  final int templateId;
  final String kind;
  final String fromMonth;
  final String? untilMonth;
  final bool isSuperseded;
  final String name;
  final int amountSatang;
  final String? expenseKind;
  final int? categoryId;
  final int? subcategoryId;
  final int? dueDay;
  final int? installmentCount;
  final String notes;
  const DbPlanVersion({
    required this.id,
    required this.templateId,
    required this.kind,
    required this.fromMonth,
    this.untilMonth,
    required this.isSuperseded,
    required this.name,
    required this.amountSatang,
    this.expenseKind,
    this.categoryId,
    this.subcategoryId,
    this.dueDay,
    this.installmentCount,
    required this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['template_id'] = Variable<int>(templateId);
    map['kind'] = Variable<String>(kind);
    map['from_month'] = Variable<String>(fromMonth);
    if (!nullToAbsent || untilMonth != null) {
      map['until_month'] = Variable<String>(untilMonth);
    }
    map['is_superseded'] = Variable<bool>(isSuperseded);
    map['name'] = Variable<String>(name);
    map['amount_satang'] = Variable<int>(amountSatang);
    if (!nullToAbsent || expenseKind != null) {
      map['expense_kind'] = Variable<String>(expenseKind);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    if (!nullToAbsent || subcategoryId != null) {
      map['subcategory_id'] = Variable<int>(subcategoryId);
    }
    if (!nullToAbsent || dueDay != null) {
      map['due_day'] = Variable<int>(dueDay);
    }
    if (!nullToAbsent || installmentCount != null) {
      map['installment_count'] = Variable<int>(installmentCount);
    }
    map['notes'] = Variable<String>(notes);
    return map;
  }

  PlanVersionsCompanion toCompanion(bool nullToAbsent) {
    return PlanVersionsCompanion(
      id: Value(id),
      templateId: Value(templateId),
      kind: Value(kind),
      fromMonth: Value(fromMonth),
      untilMonth: untilMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(untilMonth),
      isSuperseded: Value(isSuperseded),
      name: Value(name),
      amountSatang: Value(amountSatang),
      expenseKind: expenseKind == null && nullToAbsent
          ? const Value.absent()
          : Value(expenseKind),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      subcategoryId: subcategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(subcategoryId),
      dueDay: dueDay == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDay),
      installmentCount: installmentCount == null && nullToAbsent
          ? const Value.absent()
          : Value(installmentCount),
      notes: Value(notes),
    );
  }

  factory DbPlanVersion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbPlanVersion(
      id: serializer.fromJson<int>(json['id']),
      templateId: serializer.fromJson<int>(json['template_id']),
      kind: serializer.fromJson<String>(json['kind']),
      fromMonth: serializer.fromJson<String>(json['from_month']),
      untilMonth: serializer.fromJson<String?>(json['until_month']),
      isSuperseded: serializer.fromJson<bool>(json['is_superseded']),
      name: serializer.fromJson<String>(json['name']),
      amountSatang: serializer.fromJson<int>(json['amount_satang']),
      expenseKind: serializer.fromJson<String?>(json['expense_kind']),
      categoryId: serializer.fromJson<int?>(json['category_id']),
      subcategoryId: serializer.fromJson<int?>(json['subcategory_id']),
      dueDay: serializer.fromJson<int?>(json['due_day']),
      installmentCount: serializer.fromJson<int?>(json['installment_count']),
      notes: serializer.fromJson<String>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'template_id': serializer.toJson<int>(templateId),
      'kind': serializer.toJson<String>(kind),
      'from_month': serializer.toJson<String>(fromMonth),
      'until_month': serializer.toJson<String?>(untilMonth),
      'is_superseded': serializer.toJson<bool>(isSuperseded),
      'name': serializer.toJson<String>(name),
      'amount_satang': serializer.toJson<int>(amountSatang),
      'expense_kind': serializer.toJson<String?>(expenseKind),
      'category_id': serializer.toJson<int?>(categoryId),
      'subcategory_id': serializer.toJson<int?>(subcategoryId),
      'due_day': serializer.toJson<int?>(dueDay),
      'installment_count': serializer.toJson<int?>(installmentCount),
      'notes': serializer.toJson<String>(notes),
    };
  }

  DbPlanVersion copyWith({
    int? id,
    int? templateId,
    String? kind,
    String? fromMonth,
    Value<String?> untilMonth = const Value.absent(),
    bool? isSuperseded,
    String? name,
    int? amountSatang,
    Value<String?> expenseKind = const Value.absent(),
    Value<int?> categoryId = const Value.absent(),
    Value<int?> subcategoryId = const Value.absent(),
    Value<int?> dueDay = const Value.absent(),
    Value<int?> installmentCount = const Value.absent(),
    String? notes,
  }) => DbPlanVersion(
    id: id ?? this.id,
    templateId: templateId ?? this.templateId,
    kind: kind ?? this.kind,
    fromMonth: fromMonth ?? this.fromMonth,
    untilMonth: untilMonth.present ? untilMonth.value : this.untilMonth,
    isSuperseded: isSuperseded ?? this.isSuperseded,
    name: name ?? this.name,
    amountSatang: amountSatang ?? this.amountSatang,
    expenseKind: expenseKind.present ? expenseKind.value : this.expenseKind,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    subcategoryId: subcategoryId.present
        ? subcategoryId.value
        : this.subcategoryId,
    dueDay: dueDay.present ? dueDay.value : this.dueDay,
    installmentCount: installmentCount.present
        ? installmentCount.value
        : this.installmentCount,
    notes: notes ?? this.notes,
  );
  DbPlanVersion copyWithCompanion(PlanVersionsCompanion data) {
    return DbPlanVersion(
      id: data.id.present ? data.id.value : this.id,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      kind: data.kind.present ? data.kind.value : this.kind,
      fromMonth: data.fromMonth.present ? data.fromMonth.value : this.fromMonth,
      untilMonth: data.untilMonth.present
          ? data.untilMonth.value
          : this.untilMonth,
      isSuperseded: data.isSuperseded.present
          ? data.isSuperseded.value
          : this.isSuperseded,
      name: data.name.present ? data.name.value : this.name,
      amountSatang: data.amountSatang.present
          ? data.amountSatang.value
          : this.amountSatang,
      expenseKind: data.expenseKind.present
          ? data.expenseKind.value
          : this.expenseKind,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      subcategoryId: data.subcategoryId.present
          ? data.subcategoryId.value
          : this.subcategoryId,
      dueDay: data.dueDay.present ? data.dueDay.value : this.dueDay,
      installmentCount: data.installmentCount.present
          ? data.installmentCount.value
          : this.installmentCount,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbPlanVersion(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('kind: $kind, ')
          ..write('fromMonth: $fromMonth, ')
          ..write('untilMonth: $untilMonth, ')
          ..write('isSuperseded: $isSuperseded, ')
          ..write('name: $name, ')
          ..write('amountSatang: $amountSatang, ')
          ..write('expenseKind: $expenseKind, ')
          ..write('categoryId: $categoryId, ')
          ..write('subcategoryId: $subcategoryId, ')
          ..write('dueDay: $dueDay, ')
          ..write('installmentCount: $installmentCount, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    templateId,
    kind,
    fromMonth,
    untilMonth,
    isSuperseded,
    name,
    amountSatang,
    expenseKind,
    categoryId,
    subcategoryId,
    dueDay,
    installmentCount,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbPlanVersion &&
          other.id == this.id &&
          other.templateId == this.templateId &&
          other.kind == this.kind &&
          other.fromMonth == this.fromMonth &&
          other.untilMonth == this.untilMonth &&
          other.isSuperseded == this.isSuperseded &&
          other.name == this.name &&
          other.amountSatang == this.amountSatang &&
          other.expenseKind == this.expenseKind &&
          other.categoryId == this.categoryId &&
          other.subcategoryId == this.subcategoryId &&
          other.dueDay == this.dueDay &&
          other.installmentCount == this.installmentCount &&
          other.notes == this.notes);
}

class PlanVersionsCompanion extends UpdateCompanion<DbPlanVersion> {
  final Value<int> id;
  final Value<int> templateId;
  final Value<String> kind;
  final Value<String> fromMonth;
  final Value<String?> untilMonth;
  final Value<bool> isSuperseded;
  final Value<String> name;
  final Value<int> amountSatang;
  final Value<String?> expenseKind;
  final Value<int?> categoryId;
  final Value<int?> subcategoryId;
  final Value<int?> dueDay;
  final Value<int?> installmentCount;
  final Value<String> notes;
  const PlanVersionsCompanion({
    this.id = const Value.absent(),
    this.templateId = const Value.absent(),
    this.kind = const Value.absent(),
    this.fromMonth = const Value.absent(),
    this.untilMonth = const Value.absent(),
    this.isSuperseded = const Value.absent(),
    this.name = const Value.absent(),
    this.amountSatang = const Value.absent(),
    this.expenseKind = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.subcategoryId = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.installmentCount = const Value.absent(),
    this.notes = const Value.absent(),
  });
  PlanVersionsCompanion.insert({
    this.id = const Value.absent(),
    required int templateId,
    required String kind,
    required String fromMonth,
    this.untilMonth = const Value.absent(),
    this.isSuperseded = const Value.absent(),
    required String name,
    required int amountSatang,
    this.expenseKind = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.subcategoryId = const Value.absent(),
    this.dueDay = const Value.absent(),
    this.installmentCount = const Value.absent(),
    this.notes = const Value.absent(),
  }) : templateId = Value(templateId),
       kind = Value(kind),
       fromMonth = Value(fromMonth),
       name = Value(name),
       amountSatang = Value(amountSatang);
  static Insertable<DbPlanVersion> custom({
    Expression<int>? id,
    Expression<int>? templateId,
    Expression<String>? kind,
    Expression<String>? fromMonth,
    Expression<String>? untilMonth,
    Expression<bool>? isSuperseded,
    Expression<String>? name,
    Expression<int>? amountSatang,
    Expression<String>? expenseKind,
    Expression<int>? categoryId,
    Expression<int>? subcategoryId,
    Expression<int>? dueDay,
    Expression<int>? installmentCount,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (templateId != null) 'template_id': templateId,
      if (kind != null) 'kind': kind,
      if (fromMonth != null) 'from_month': fromMonth,
      if (untilMonth != null) 'until_month': untilMonth,
      if (isSuperseded != null) 'is_superseded': isSuperseded,
      if (name != null) 'name': name,
      if (amountSatang != null) 'amount_satang': amountSatang,
      if (expenseKind != null) 'expense_kind': expenseKind,
      if (categoryId != null) 'category_id': categoryId,
      if (subcategoryId != null) 'subcategory_id': subcategoryId,
      if (dueDay != null) 'due_day': dueDay,
      if (installmentCount != null) 'installment_count': installmentCount,
      if (notes != null) 'notes': notes,
    });
  }

  PlanVersionsCompanion copyWith({
    Value<int>? id,
    Value<int>? templateId,
    Value<String>? kind,
    Value<String>? fromMonth,
    Value<String?>? untilMonth,
    Value<bool>? isSuperseded,
    Value<String>? name,
    Value<int>? amountSatang,
    Value<String?>? expenseKind,
    Value<int?>? categoryId,
    Value<int?>? subcategoryId,
    Value<int?>? dueDay,
    Value<int?>? installmentCount,
    Value<String>? notes,
  }) {
    return PlanVersionsCompanion(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      kind: kind ?? this.kind,
      fromMonth: fromMonth ?? this.fromMonth,
      untilMonth: untilMonth ?? this.untilMonth,
      isSuperseded: isSuperseded ?? this.isSuperseded,
      name: name ?? this.name,
      amountSatang: amountSatang ?? this.amountSatang,
      expenseKind: expenseKind ?? this.expenseKind,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      dueDay: dueDay ?? this.dueDay,
      installmentCount: installmentCount ?? this.installmentCount,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<int>(templateId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (fromMonth.present) {
      map['from_month'] = Variable<String>(fromMonth.value);
    }
    if (untilMonth.present) {
      map['until_month'] = Variable<String>(untilMonth.value);
    }
    if (isSuperseded.present) {
      map['is_superseded'] = Variable<bool>(isSuperseded.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amountSatang.present) {
      map['amount_satang'] = Variable<int>(amountSatang.value);
    }
    if (expenseKind.present) {
      map['expense_kind'] = Variable<String>(expenseKind.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (subcategoryId.present) {
      map['subcategory_id'] = Variable<int>(subcategoryId.value);
    }
    if (dueDay.present) {
      map['due_day'] = Variable<int>(dueDay.value);
    }
    if (installmentCount.present) {
      map['installment_count'] = Variable<int>(installmentCount.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanVersionsCompanion(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('kind: $kind, ')
          ..write('fromMonth: $fromMonth, ')
          ..write('untilMonth: $untilMonth, ')
          ..write('isSuperseded: $isSuperseded, ')
          ..write('name: $name, ')
          ..write('amountSatang: $amountSatang, ')
          ..write('expenseKind: $expenseKind, ')
          ..write('categoryId: $categoryId, ')
          ..write('subcategoryId: $subcategoryId, ')
          ..write('dueDay: $dueDay, ')
          ..write('installmentCount: $installmentCount, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class ExpenseEntries extends Table
    with TableInfo<ExpenseEntries, DbExpenseEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ExpenseEntries(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sourceTemplateIdMeta = const VerificationMeta(
    'sourceTemplateId',
  );
  late final GeneratedColumn<int> sourceTemplateId = GeneratedColumn<int>(
    'source_template_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _sourceVersionIdMeta = const VerificationMeta(
    'sourceVersionId',
  );
  late final GeneratedColumn<int> sourceVersionId = GeneratedColumn<int>(
    'source_version_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _sourceKindMeta = const VerificationMeta(
    'sourceKind',
  );
  late final GeneratedColumn<String> sourceKind = GeneratedColumn<String>(
    'source_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT \'expense\' CHECK (source_kind = \'expense\')',
    defaultValue: const CustomExpression('\'expense\''),
  );
  static const VerificationMeta _monthMeta = const VerificationMeta('month');
  late final GeneratedColumn<String> month = GeneratedColumn<String>(
    'month',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(month) = 7 AND substr(month, 1, 4) BETWEEN \'0001\' AND \'9999\' AND strftime(\'%Y-%m\', month || \'-01\') IS month)',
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
  static const VerificationMeta _expenseKindMeta = const VerificationMeta(
    'expenseKind',
  );
  late final GeneratedColumn<String> expenseKind = GeneratedColumn<String>(
    'expense_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (expense_kind IN (\'fixed\', \'variable\', \'installment\'))',
  );
  static const VerificationMeta _plannedSatangMeta = const VerificationMeta(
    'plannedSatang',
  );
  late final GeneratedColumn<int> plannedSatang = GeneratedColumn<int>(
    'planned_satang',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (typeof(planned_satang) = \'integer\' AND planned_satang >= 0)',
  );
  static const VerificationMeta _actualSatangMeta = const VerificationMeta(
    'actualSatang',
  );
  late final GeneratedColumn<int> actualSatang = GeneratedColumn<int>(
    'actual_satang',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (actual_satang IS NULL OR(typeof(actual_satang) = \'integer\' AND actual_satang >= 0))',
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
  static const VerificationMeta _dueOnMeta = const VerificationMeta('dueOn');
  late final GeneratedColumn<String> dueOn = GeneratedColumn<String>(
    'due_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (due_on IS NULL OR(length(due_on) = 10 AND substr(due_on, 1, 4) BETWEEN \'0001\' AND \'9999\' AND date(due_on, \'+0 days\') IS due_on))',
  );
  static const VerificationMeta _paidOnMeta = const VerificationMeta('paidOn');
  late final GeneratedColumn<String> paidOn = GeneratedColumn<String>(
    'paid_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (paid_on IS NULL OR(length(paid_on) = 10 AND substr(paid_on, 1, 4) BETWEEN \'0001\' AND \'9999\' AND date(paid_on, \'+0 days\') IS paid_on))',
  );
  static const VerificationMeta _isOverrideMeta = const VerificationMeta(
    'isOverride',
  );
  late final GeneratedColumn<bool> isOverride = GeneratedColumn<bool>(
    'is_override',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE CHECK (is_override IN (0, 1))',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _isCancelledMeta = const VerificationMeta(
    'isCancelled',
  );
  late final GeneratedColumn<bool> isCancelled = GeneratedColumn<bool>(
    'is_cancelled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE CHECK (is_cancelled IN (0, 1))',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _installmentNumberMeta = const VerificationMeta(
    'installmentNumber',
  );
  late final GeneratedColumn<int> installmentNumber = GeneratedColumn<int>(
    'installment_number',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _installmentCountMeta = const VerificationMeta(
    'installmentCount',
  );
  late final GeneratedColumn<int> installmentCount = GeneratedColumn<int>(
    'installment_count',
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
    sourceTemplateId,
    sourceVersionId,
    sourceKind,
    month,
    name,
    expenseKind,
    plannedSatang,
    actualSatang,
    categoryId,
    subcategoryId,
    dueOn,
    paidOn,
    isOverride,
    isCancelled,
    installmentNumber,
    installmentCount,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expense_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbExpenseEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source_template_id')) {
      context.handle(
        _sourceTemplateIdMeta,
        sourceTemplateId.isAcceptableOrUnknown(
          data['source_template_id']!,
          _sourceTemplateIdMeta,
        ),
      );
    }
    if (data.containsKey('source_version_id')) {
      context.handle(
        _sourceVersionIdMeta,
        sourceVersionId.isAcceptableOrUnknown(
          data['source_version_id']!,
          _sourceVersionIdMeta,
        ),
      );
    }
    if (data.containsKey('source_kind')) {
      context.handle(
        _sourceKindMeta,
        sourceKind.isAcceptableOrUnknown(data['source_kind']!, _sourceKindMeta),
      );
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    } else if (isInserting) {
      context.missing(_monthMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('expense_kind')) {
      context.handle(
        _expenseKindMeta,
        expenseKind.isAcceptableOrUnknown(
          data['expense_kind']!,
          _expenseKindMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expenseKindMeta);
    }
    if (data.containsKey('planned_satang')) {
      context.handle(
        _plannedSatangMeta,
        plannedSatang.isAcceptableOrUnknown(
          data['planned_satang']!,
          _plannedSatangMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_plannedSatangMeta);
    }
    if (data.containsKey('actual_satang')) {
      context.handle(
        _actualSatangMeta,
        actualSatang.isAcceptableOrUnknown(
          data['actual_satang']!,
          _actualSatangMeta,
        ),
      );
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
    if (data.containsKey('due_on')) {
      context.handle(
        _dueOnMeta,
        dueOn.isAcceptableOrUnknown(data['due_on']!, _dueOnMeta),
      );
    }
    if (data.containsKey('paid_on')) {
      context.handle(
        _paidOnMeta,
        paidOn.isAcceptableOrUnknown(data['paid_on']!, _paidOnMeta),
      );
    }
    if (data.containsKey('is_override')) {
      context.handle(
        _isOverrideMeta,
        isOverride.isAcceptableOrUnknown(data['is_override']!, _isOverrideMeta),
      );
    }
    if (data.containsKey('is_cancelled')) {
      context.handle(
        _isCancelledMeta,
        isCancelled.isAcceptableOrUnknown(
          data['is_cancelled']!,
          _isCancelledMeta,
        ),
      );
    }
    if (data.containsKey('installment_number')) {
      context.handle(
        _installmentNumberMeta,
        installmentNumber.isAcceptableOrUnknown(
          data['installment_number']!,
          _installmentNumberMeta,
        ),
      );
    }
    if (data.containsKey('installment_count')) {
      context.handle(
        _installmentCountMeta,
        installmentCount.isAcceptableOrUnknown(
          data['installment_count']!,
          _installmentCountMeta,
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {sourceTemplateId, month},
  ];
  @override
  DbExpenseEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbExpenseEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sourceTemplateId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_template_id'],
      ),
      sourceVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_version_id'],
      ),
      sourceKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_kind'],
      )!,
      month: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}month'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      expenseKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expense_kind'],
      )!,
      plannedSatang: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}planned_satang'],
      )!,
      actualSatang: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}actual_satang'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      )!,
      subcategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subcategory_id'],
      ),
      dueOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due_on'],
      ),
      paidOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paid_on'],
      ),
      isOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_override'],
      )!,
      isCancelled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_cancelled'],
      )!,
      installmentNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installment_number'],
      ),
      installmentCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}installment_count'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
    );
  }

  @override
  ExpenseEntries createAlias(String alias) {
    return ExpenseEntries(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(source_version_id, source_template_id, source_kind)REFERENCES plan_versions(id, template_id, kind)ON DELETE RESTRICT',
    'FOREIGN KEY(subcategory_id, category_id)REFERENCES categories(id, parent_id)ON DELETE RESTRICT',
    'CHECK((source_template_id IS NULL)=(source_version_id IS NULL))',
    'CHECK(due_on IS NULL OR substr(due_on, 1, 7) = month)',
    'CHECK(paid_on IS NULL OR actual_satang IS NOT NULL)',
    'CHECK(is_cancelled = FALSE OR(paid_on IS NULL AND source_template_id IS NOT NULL))',
    'CHECK((expense_kind = \'installment\' AND source_template_id IS NOT NULL AND installment_number IS NOT NULL AND installment_count IS NOT NULL AND typeof(installment_number) = \'integer\' AND typeof(installment_count) = \'integer\' AND installment_number BETWEEN 1 AND installment_count)OR(expense_kind != \'installment\' AND installment_number IS NULL AND installment_count IS NULL))',
    'UNIQUE(source_template_id, month)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class DbExpenseEntry extends DataClass implements Insertable<DbExpenseEntry> {
  final int id;
  final int? sourceTemplateId;
  final int? sourceVersionId;
  final String sourceKind;
  final String month;
  final String name;
  final String expenseKind;
  final int plannedSatang;
  final int? actualSatang;
  final int categoryId;
  final int? subcategoryId;
  final String? dueOn;
  final String? paidOn;
  final bool isOverride;
  final bool isCancelled;
  final int? installmentNumber;
  final int? installmentCount;
  final String notes;
  const DbExpenseEntry({
    required this.id,
    this.sourceTemplateId,
    this.sourceVersionId,
    required this.sourceKind,
    required this.month,
    required this.name,
    required this.expenseKind,
    required this.plannedSatang,
    this.actualSatang,
    required this.categoryId,
    this.subcategoryId,
    this.dueOn,
    this.paidOn,
    required this.isOverride,
    required this.isCancelled,
    this.installmentNumber,
    this.installmentCount,
    required this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || sourceTemplateId != null) {
      map['source_template_id'] = Variable<int>(sourceTemplateId);
    }
    if (!nullToAbsent || sourceVersionId != null) {
      map['source_version_id'] = Variable<int>(sourceVersionId);
    }
    map['source_kind'] = Variable<String>(sourceKind);
    map['month'] = Variable<String>(month);
    map['name'] = Variable<String>(name);
    map['expense_kind'] = Variable<String>(expenseKind);
    map['planned_satang'] = Variable<int>(plannedSatang);
    if (!nullToAbsent || actualSatang != null) {
      map['actual_satang'] = Variable<int>(actualSatang);
    }
    map['category_id'] = Variable<int>(categoryId);
    if (!nullToAbsent || subcategoryId != null) {
      map['subcategory_id'] = Variable<int>(subcategoryId);
    }
    if (!nullToAbsent || dueOn != null) {
      map['due_on'] = Variable<String>(dueOn);
    }
    if (!nullToAbsent || paidOn != null) {
      map['paid_on'] = Variable<String>(paidOn);
    }
    map['is_override'] = Variable<bool>(isOverride);
    map['is_cancelled'] = Variable<bool>(isCancelled);
    if (!nullToAbsent || installmentNumber != null) {
      map['installment_number'] = Variable<int>(installmentNumber);
    }
    if (!nullToAbsent || installmentCount != null) {
      map['installment_count'] = Variable<int>(installmentCount);
    }
    map['notes'] = Variable<String>(notes);
    return map;
  }

  ExpenseEntriesCompanion toCompanion(bool nullToAbsent) {
    return ExpenseEntriesCompanion(
      id: Value(id),
      sourceTemplateId: sourceTemplateId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceTemplateId),
      sourceVersionId: sourceVersionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceVersionId),
      sourceKind: Value(sourceKind),
      month: Value(month),
      name: Value(name),
      expenseKind: Value(expenseKind),
      plannedSatang: Value(plannedSatang),
      actualSatang: actualSatang == null && nullToAbsent
          ? const Value.absent()
          : Value(actualSatang),
      categoryId: Value(categoryId),
      subcategoryId: subcategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(subcategoryId),
      dueOn: dueOn == null && nullToAbsent
          ? const Value.absent()
          : Value(dueOn),
      paidOn: paidOn == null && nullToAbsent
          ? const Value.absent()
          : Value(paidOn),
      isOverride: Value(isOverride),
      isCancelled: Value(isCancelled),
      installmentNumber: installmentNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(installmentNumber),
      installmentCount: installmentCount == null && nullToAbsent
          ? const Value.absent()
          : Value(installmentCount),
      notes: Value(notes),
    );
  }

  factory DbExpenseEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbExpenseEntry(
      id: serializer.fromJson<int>(json['id']),
      sourceTemplateId: serializer.fromJson<int?>(json['source_template_id']),
      sourceVersionId: serializer.fromJson<int?>(json['source_version_id']),
      sourceKind: serializer.fromJson<String>(json['source_kind']),
      month: serializer.fromJson<String>(json['month']),
      name: serializer.fromJson<String>(json['name']),
      expenseKind: serializer.fromJson<String>(json['expense_kind']),
      plannedSatang: serializer.fromJson<int>(json['planned_satang']),
      actualSatang: serializer.fromJson<int?>(json['actual_satang']),
      categoryId: serializer.fromJson<int>(json['category_id']),
      subcategoryId: serializer.fromJson<int?>(json['subcategory_id']),
      dueOn: serializer.fromJson<String?>(json['due_on']),
      paidOn: serializer.fromJson<String?>(json['paid_on']),
      isOverride: serializer.fromJson<bool>(json['is_override']),
      isCancelled: serializer.fromJson<bool>(json['is_cancelled']),
      installmentNumber: serializer.fromJson<int?>(json['installment_number']),
      installmentCount: serializer.fromJson<int?>(json['installment_count']),
      notes: serializer.fromJson<String>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'source_template_id': serializer.toJson<int?>(sourceTemplateId),
      'source_version_id': serializer.toJson<int?>(sourceVersionId),
      'source_kind': serializer.toJson<String>(sourceKind),
      'month': serializer.toJson<String>(month),
      'name': serializer.toJson<String>(name),
      'expense_kind': serializer.toJson<String>(expenseKind),
      'planned_satang': serializer.toJson<int>(plannedSatang),
      'actual_satang': serializer.toJson<int?>(actualSatang),
      'category_id': serializer.toJson<int>(categoryId),
      'subcategory_id': serializer.toJson<int?>(subcategoryId),
      'due_on': serializer.toJson<String?>(dueOn),
      'paid_on': serializer.toJson<String?>(paidOn),
      'is_override': serializer.toJson<bool>(isOverride),
      'is_cancelled': serializer.toJson<bool>(isCancelled),
      'installment_number': serializer.toJson<int?>(installmentNumber),
      'installment_count': serializer.toJson<int?>(installmentCount),
      'notes': serializer.toJson<String>(notes),
    };
  }

  DbExpenseEntry copyWith({
    int? id,
    Value<int?> sourceTemplateId = const Value.absent(),
    Value<int?> sourceVersionId = const Value.absent(),
    String? sourceKind,
    String? month,
    String? name,
    String? expenseKind,
    int? plannedSatang,
    Value<int?> actualSatang = const Value.absent(),
    int? categoryId,
    Value<int?> subcategoryId = const Value.absent(),
    Value<String?> dueOn = const Value.absent(),
    Value<String?> paidOn = const Value.absent(),
    bool? isOverride,
    bool? isCancelled,
    Value<int?> installmentNumber = const Value.absent(),
    Value<int?> installmentCount = const Value.absent(),
    String? notes,
  }) => DbExpenseEntry(
    id: id ?? this.id,
    sourceTemplateId: sourceTemplateId.present
        ? sourceTemplateId.value
        : this.sourceTemplateId,
    sourceVersionId: sourceVersionId.present
        ? sourceVersionId.value
        : this.sourceVersionId,
    sourceKind: sourceKind ?? this.sourceKind,
    month: month ?? this.month,
    name: name ?? this.name,
    expenseKind: expenseKind ?? this.expenseKind,
    plannedSatang: plannedSatang ?? this.plannedSatang,
    actualSatang: actualSatang.present ? actualSatang.value : this.actualSatang,
    categoryId: categoryId ?? this.categoryId,
    subcategoryId: subcategoryId.present
        ? subcategoryId.value
        : this.subcategoryId,
    dueOn: dueOn.present ? dueOn.value : this.dueOn,
    paidOn: paidOn.present ? paidOn.value : this.paidOn,
    isOverride: isOverride ?? this.isOverride,
    isCancelled: isCancelled ?? this.isCancelled,
    installmentNumber: installmentNumber.present
        ? installmentNumber.value
        : this.installmentNumber,
    installmentCount: installmentCount.present
        ? installmentCount.value
        : this.installmentCount,
    notes: notes ?? this.notes,
  );
  DbExpenseEntry copyWithCompanion(ExpenseEntriesCompanion data) {
    return DbExpenseEntry(
      id: data.id.present ? data.id.value : this.id,
      sourceTemplateId: data.sourceTemplateId.present
          ? data.sourceTemplateId.value
          : this.sourceTemplateId,
      sourceVersionId: data.sourceVersionId.present
          ? data.sourceVersionId.value
          : this.sourceVersionId,
      sourceKind: data.sourceKind.present
          ? data.sourceKind.value
          : this.sourceKind,
      month: data.month.present ? data.month.value : this.month,
      name: data.name.present ? data.name.value : this.name,
      expenseKind: data.expenseKind.present
          ? data.expenseKind.value
          : this.expenseKind,
      plannedSatang: data.plannedSatang.present
          ? data.plannedSatang.value
          : this.plannedSatang,
      actualSatang: data.actualSatang.present
          ? data.actualSatang.value
          : this.actualSatang,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      subcategoryId: data.subcategoryId.present
          ? data.subcategoryId.value
          : this.subcategoryId,
      dueOn: data.dueOn.present ? data.dueOn.value : this.dueOn,
      paidOn: data.paidOn.present ? data.paidOn.value : this.paidOn,
      isOverride: data.isOverride.present
          ? data.isOverride.value
          : this.isOverride,
      isCancelled: data.isCancelled.present
          ? data.isCancelled.value
          : this.isCancelled,
      installmentNumber: data.installmentNumber.present
          ? data.installmentNumber.value
          : this.installmentNumber,
      installmentCount: data.installmentCount.present
          ? data.installmentCount.value
          : this.installmentCount,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbExpenseEntry(')
          ..write('id: $id, ')
          ..write('sourceTemplateId: $sourceTemplateId, ')
          ..write('sourceVersionId: $sourceVersionId, ')
          ..write('sourceKind: $sourceKind, ')
          ..write('month: $month, ')
          ..write('name: $name, ')
          ..write('expenseKind: $expenseKind, ')
          ..write('plannedSatang: $plannedSatang, ')
          ..write('actualSatang: $actualSatang, ')
          ..write('categoryId: $categoryId, ')
          ..write('subcategoryId: $subcategoryId, ')
          ..write('dueOn: $dueOn, ')
          ..write('paidOn: $paidOn, ')
          ..write('isOverride: $isOverride, ')
          ..write('isCancelled: $isCancelled, ')
          ..write('installmentNumber: $installmentNumber, ')
          ..write('installmentCount: $installmentCount, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourceTemplateId,
    sourceVersionId,
    sourceKind,
    month,
    name,
    expenseKind,
    plannedSatang,
    actualSatang,
    categoryId,
    subcategoryId,
    dueOn,
    paidOn,
    isOverride,
    isCancelled,
    installmentNumber,
    installmentCount,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbExpenseEntry &&
          other.id == this.id &&
          other.sourceTemplateId == this.sourceTemplateId &&
          other.sourceVersionId == this.sourceVersionId &&
          other.sourceKind == this.sourceKind &&
          other.month == this.month &&
          other.name == this.name &&
          other.expenseKind == this.expenseKind &&
          other.plannedSatang == this.plannedSatang &&
          other.actualSatang == this.actualSatang &&
          other.categoryId == this.categoryId &&
          other.subcategoryId == this.subcategoryId &&
          other.dueOn == this.dueOn &&
          other.paidOn == this.paidOn &&
          other.isOverride == this.isOverride &&
          other.isCancelled == this.isCancelled &&
          other.installmentNumber == this.installmentNumber &&
          other.installmentCount == this.installmentCount &&
          other.notes == this.notes);
}

class ExpenseEntriesCompanion extends UpdateCompanion<DbExpenseEntry> {
  final Value<int> id;
  final Value<int?> sourceTemplateId;
  final Value<int?> sourceVersionId;
  final Value<String> sourceKind;
  final Value<String> month;
  final Value<String> name;
  final Value<String> expenseKind;
  final Value<int> plannedSatang;
  final Value<int?> actualSatang;
  final Value<int> categoryId;
  final Value<int?> subcategoryId;
  final Value<String?> dueOn;
  final Value<String?> paidOn;
  final Value<bool> isOverride;
  final Value<bool> isCancelled;
  final Value<int?> installmentNumber;
  final Value<int?> installmentCount;
  final Value<String> notes;
  const ExpenseEntriesCompanion({
    this.id = const Value.absent(),
    this.sourceTemplateId = const Value.absent(),
    this.sourceVersionId = const Value.absent(),
    this.sourceKind = const Value.absent(),
    this.month = const Value.absent(),
    this.name = const Value.absent(),
    this.expenseKind = const Value.absent(),
    this.plannedSatang = const Value.absent(),
    this.actualSatang = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.subcategoryId = const Value.absent(),
    this.dueOn = const Value.absent(),
    this.paidOn = const Value.absent(),
    this.isOverride = const Value.absent(),
    this.isCancelled = const Value.absent(),
    this.installmentNumber = const Value.absent(),
    this.installmentCount = const Value.absent(),
    this.notes = const Value.absent(),
  });
  ExpenseEntriesCompanion.insert({
    this.id = const Value.absent(),
    this.sourceTemplateId = const Value.absent(),
    this.sourceVersionId = const Value.absent(),
    this.sourceKind = const Value.absent(),
    required String month,
    required String name,
    required String expenseKind,
    required int plannedSatang,
    this.actualSatang = const Value.absent(),
    required int categoryId,
    this.subcategoryId = const Value.absent(),
    this.dueOn = const Value.absent(),
    this.paidOn = const Value.absent(),
    this.isOverride = const Value.absent(),
    this.isCancelled = const Value.absent(),
    this.installmentNumber = const Value.absent(),
    this.installmentCount = const Value.absent(),
    this.notes = const Value.absent(),
  }) : month = Value(month),
       name = Value(name),
       expenseKind = Value(expenseKind),
       plannedSatang = Value(plannedSatang),
       categoryId = Value(categoryId);
  static Insertable<DbExpenseEntry> custom({
    Expression<int>? id,
    Expression<int>? sourceTemplateId,
    Expression<int>? sourceVersionId,
    Expression<String>? sourceKind,
    Expression<String>? month,
    Expression<String>? name,
    Expression<String>? expenseKind,
    Expression<int>? plannedSatang,
    Expression<int>? actualSatang,
    Expression<int>? categoryId,
    Expression<int>? subcategoryId,
    Expression<String>? dueOn,
    Expression<String>? paidOn,
    Expression<bool>? isOverride,
    Expression<bool>? isCancelled,
    Expression<int>? installmentNumber,
    Expression<int>? installmentCount,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceTemplateId != null) 'source_template_id': sourceTemplateId,
      if (sourceVersionId != null) 'source_version_id': sourceVersionId,
      if (sourceKind != null) 'source_kind': sourceKind,
      if (month != null) 'month': month,
      if (name != null) 'name': name,
      if (expenseKind != null) 'expense_kind': expenseKind,
      if (plannedSatang != null) 'planned_satang': plannedSatang,
      if (actualSatang != null) 'actual_satang': actualSatang,
      if (categoryId != null) 'category_id': categoryId,
      if (subcategoryId != null) 'subcategory_id': subcategoryId,
      if (dueOn != null) 'due_on': dueOn,
      if (paidOn != null) 'paid_on': paidOn,
      if (isOverride != null) 'is_override': isOverride,
      if (isCancelled != null) 'is_cancelled': isCancelled,
      if (installmentNumber != null) 'installment_number': installmentNumber,
      if (installmentCount != null) 'installment_count': installmentCount,
      if (notes != null) 'notes': notes,
    });
  }

  ExpenseEntriesCompanion copyWith({
    Value<int>? id,
    Value<int?>? sourceTemplateId,
    Value<int?>? sourceVersionId,
    Value<String>? sourceKind,
    Value<String>? month,
    Value<String>? name,
    Value<String>? expenseKind,
    Value<int>? plannedSatang,
    Value<int?>? actualSatang,
    Value<int>? categoryId,
    Value<int?>? subcategoryId,
    Value<String?>? dueOn,
    Value<String?>? paidOn,
    Value<bool>? isOverride,
    Value<bool>? isCancelled,
    Value<int?>? installmentNumber,
    Value<int?>? installmentCount,
    Value<String>? notes,
  }) {
    return ExpenseEntriesCompanion(
      id: id ?? this.id,
      sourceTemplateId: sourceTemplateId ?? this.sourceTemplateId,
      sourceVersionId: sourceVersionId ?? this.sourceVersionId,
      sourceKind: sourceKind ?? this.sourceKind,
      month: month ?? this.month,
      name: name ?? this.name,
      expenseKind: expenseKind ?? this.expenseKind,
      plannedSatang: plannedSatang ?? this.plannedSatang,
      actualSatang: actualSatang ?? this.actualSatang,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      dueOn: dueOn ?? this.dueOn,
      paidOn: paidOn ?? this.paidOn,
      isOverride: isOverride ?? this.isOverride,
      isCancelled: isCancelled ?? this.isCancelled,
      installmentNumber: installmentNumber ?? this.installmentNumber,
      installmentCount: installmentCount ?? this.installmentCount,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sourceTemplateId.present) {
      map['source_template_id'] = Variable<int>(sourceTemplateId.value);
    }
    if (sourceVersionId.present) {
      map['source_version_id'] = Variable<int>(sourceVersionId.value);
    }
    if (sourceKind.present) {
      map['source_kind'] = Variable<String>(sourceKind.value);
    }
    if (month.present) {
      map['month'] = Variable<String>(month.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (expenseKind.present) {
      map['expense_kind'] = Variable<String>(expenseKind.value);
    }
    if (plannedSatang.present) {
      map['planned_satang'] = Variable<int>(plannedSatang.value);
    }
    if (actualSatang.present) {
      map['actual_satang'] = Variable<int>(actualSatang.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (subcategoryId.present) {
      map['subcategory_id'] = Variable<int>(subcategoryId.value);
    }
    if (dueOn.present) {
      map['due_on'] = Variable<String>(dueOn.value);
    }
    if (paidOn.present) {
      map['paid_on'] = Variable<String>(paidOn.value);
    }
    if (isOverride.present) {
      map['is_override'] = Variable<bool>(isOverride.value);
    }
    if (isCancelled.present) {
      map['is_cancelled'] = Variable<bool>(isCancelled.value);
    }
    if (installmentNumber.present) {
      map['installment_number'] = Variable<int>(installmentNumber.value);
    }
    if (installmentCount.present) {
      map['installment_count'] = Variable<int>(installmentCount.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpenseEntriesCompanion(')
          ..write('id: $id, ')
          ..write('sourceTemplateId: $sourceTemplateId, ')
          ..write('sourceVersionId: $sourceVersionId, ')
          ..write('sourceKind: $sourceKind, ')
          ..write('month: $month, ')
          ..write('name: $name, ')
          ..write('expenseKind: $expenseKind, ')
          ..write('plannedSatang: $plannedSatang, ')
          ..write('actualSatang: $actualSatang, ')
          ..write('categoryId: $categoryId, ')
          ..write('subcategoryId: $subcategoryId, ')
          ..write('dueOn: $dueOn, ')
          ..write('paidOn: $paidOn, ')
          ..write('isOverride: $isOverride, ')
          ..write('isCancelled: $isCancelled, ')
          ..write('installmentNumber: $installmentNumber, ')
          ..write('installmentCount: $installmentCount, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

class IncomeEntries extends Table with TableInfo<IncomeEntries, DbIncomeEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  IncomeEntries(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _sourceTemplateIdMeta = const VerificationMeta(
    'sourceTemplateId',
  );
  late final GeneratedColumn<int> sourceTemplateId = GeneratedColumn<int>(
    'source_template_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _sourceVersionIdMeta = const VerificationMeta(
    'sourceVersionId',
  );
  late final GeneratedColumn<int> sourceVersionId = GeneratedColumn<int>(
    'source_version_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _sourceKindMeta = const VerificationMeta(
    'sourceKind',
  );
  late final GeneratedColumn<String> sourceKind = GeneratedColumn<String>(
    'source_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT \'income\' CHECK (source_kind = \'income\')',
    defaultValue: const CustomExpression('\'income\''),
  );
  static const VerificationMeta _monthMeta = const VerificationMeta('month');
  late final GeneratedColumn<String> month = GeneratedColumn<String>(
    'month',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(month) = 7 AND substr(month, 1, 4) BETWEEN \'0001\' AND \'9999\' AND strftime(\'%Y-%m\', month || \'-01\') IS month)',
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
  static const VerificationMeta _receivedOnMeta = const VerificationMeta(
    'receivedOn',
  );
  late final GeneratedColumn<String> receivedOn = GeneratedColumn<String>(
    'received_on',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (received_on IS NULL OR(length(received_on) = 10 AND substr(received_on, 1, 4) BETWEEN \'0001\' AND \'9999\' AND date(received_on, \'+0 days\') IS received_on))',
  );
  static const VerificationMeta _isOverrideMeta = const VerificationMeta(
    'isOverride',
  );
  late final GeneratedColumn<bool> isOverride = GeneratedColumn<bool>(
    'is_override',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE CHECK (is_override IN (0, 1))',
    defaultValue: const CustomExpression('FALSE'),
  );
  static const VerificationMeta _isCancelledMeta = const VerificationMeta(
    'isCancelled',
  );
  late final GeneratedColumn<bool> isCancelled = GeneratedColumn<bool>(
    'is_cancelled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT FALSE CHECK (is_cancelled IN (0, 1))',
    defaultValue: const CustomExpression('FALSE'),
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
    sourceTemplateId,
    sourceVersionId,
    sourceKind,
    month,
    name,
    amountSatang,
    receivedOn,
    isOverride,
    isCancelled,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'income_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<DbIncomeEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source_template_id')) {
      context.handle(
        _sourceTemplateIdMeta,
        sourceTemplateId.isAcceptableOrUnknown(
          data['source_template_id']!,
          _sourceTemplateIdMeta,
        ),
      );
    }
    if (data.containsKey('source_version_id')) {
      context.handle(
        _sourceVersionIdMeta,
        sourceVersionId.isAcceptableOrUnknown(
          data['source_version_id']!,
          _sourceVersionIdMeta,
        ),
      );
    }
    if (data.containsKey('source_kind')) {
      context.handle(
        _sourceKindMeta,
        sourceKind.isAcceptableOrUnknown(data['source_kind']!, _sourceKindMeta),
      );
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    } else if (isInserting) {
      context.missing(_monthMeta);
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
    if (data.containsKey('received_on')) {
      context.handle(
        _receivedOnMeta,
        receivedOn.isAcceptableOrUnknown(data['received_on']!, _receivedOnMeta),
      );
    }
    if (data.containsKey('is_override')) {
      context.handle(
        _isOverrideMeta,
        isOverride.isAcceptableOrUnknown(data['is_override']!, _isOverrideMeta),
      );
    }
    if (data.containsKey('is_cancelled')) {
      context.handle(
        _isCancelledMeta,
        isCancelled.isAcceptableOrUnknown(
          data['is_cancelled']!,
          _isCancelledMeta,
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {sourceTemplateId, month},
  ];
  @override
  DbIncomeEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DbIncomeEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sourceTemplateId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_template_id'],
      ),
      sourceVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}source_version_id'],
      ),
      sourceKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_kind'],
      )!,
      month: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}month'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      amountSatang: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_satang'],
      )!,
      receivedOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}received_on'],
      ),
      isOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_override'],
      )!,
      isCancelled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_cancelled'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
    );
  }

  @override
  IncomeEntries createAlias(String alias) {
    return IncomeEntries(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(source_version_id, source_template_id, source_kind)REFERENCES plan_versions(id, template_id, kind)ON DELETE RESTRICT',
    'CHECK((source_template_id IS NULL)=(source_version_id IS NULL))',
    'CHECK(received_on IS NULL OR substr(received_on, 1, 7) = month)',
    'CHECK(is_cancelled = FALSE OR source_template_id IS NOT NULL)',
    'UNIQUE(source_template_id, month)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class DbIncomeEntry extends DataClass implements Insertable<DbIncomeEntry> {
  final int id;
  final int? sourceTemplateId;
  final int? sourceVersionId;
  final String sourceKind;
  final String month;
  final String name;
  final int amountSatang;
  final String? receivedOn;
  final bool isOverride;
  final bool isCancelled;
  final String notes;
  const DbIncomeEntry({
    required this.id,
    this.sourceTemplateId,
    this.sourceVersionId,
    required this.sourceKind,
    required this.month,
    required this.name,
    required this.amountSatang,
    this.receivedOn,
    required this.isOverride,
    required this.isCancelled,
    required this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || sourceTemplateId != null) {
      map['source_template_id'] = Variable<int>(sourceTemplateId);
    }
    if (!nullToAbsent || sourceVersionId != null) {
      map['source_version_id'] = Variable<int>(sourceVersionId);
    }
    map['source_kind'] = Variable<String>(sourceKind);
    map['month'] = Variable<String>(month);
    map['name'] = Variable<String>(name);
    map['amount_satang'] = Variable<int>(amountSatang);
    if (!nullToAbsent || receivedOn != null) {
      map['received_on'] = Variable<String>(receivedOn);
    }
    map['is_override'] = Variable<bool>(isOverride);
    map['is_cancelled'] = Variable<bool>(isCancelled);
    map['notes'] = Variable<String>(notes);
    return map;
  }

  IncomeEntriesCompanion toCompanion(bool nullToAbsent) {
    return IncomeEntriesCompanion(
      id: Value(id),
      sourceTemplateId: sourceTemplateId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceTemplateId),
      sourceVersionId: sourceVersionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceVersionId),
      sourceKind: Value(sourceKind),
      month: Value(month),
      name: Value(name),
      amountSatang: Value(amountSatang),
      receivedOn: receivedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(receivedOn),
      isOverride: Value(isOverride),
      isCancelled: Value(isCancelled),
      notes: Value(notes),
    );
  }

  factory DbIncomeEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DbIncomeEntry(
      id: serializer.fromJson<int>(json['id']),
      sourceTemplateId: serializer.fromJson<int?>(json['source_template_id']),
      sourceVersionId: serializer.fromJson<int?>(json['source_version_id']),
      sourceKind: serializer.fromJson<String>(json['source_kind']),
      month: serializer.fromJson<String>(json['month']),
      name: serializer.fromJson<String>(json['name']),
      amountSatang: serializer.fromJson<int>(json['amount_satang']),
      receivedOn: serializer.fromJson<String?>(json['received_on']),
      isOverride: serializer.fromJson<bool>(json['is_override']),
      isCancelled: serializer.fromJson<bool>(json['is_cancelled']),
      notes: serializer.fromJson<String>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'source_template_id': serializer.toJson<int?>(sourceTemplateId),
      'source_version_id': serializer.toJson<int?>(sourceVersionId),
      'source_kind': serializer.toJson<String>(sourceKind),
      'month': serializer.toJson<String>(month),
      'name': serializer.toJson<String>(name),
      'amount_satang': serializer.toJson<int>(amountSatang),
      'received_on': serializer.toJson<String?>(receivedOn),
      'is_override': serializer.toJson<bool>(isOverride),
      'is_cancelled': serializer.toJson<bool>(isCancelled),
      'notes': serializer.toJson<String>(notes),
    };
  }

  DbIncomeEntry copyWith({
    int? id,
    Value<int?> sourceTemplateId = const Value.absent(),
    Value<int?> sourceVersionId = const Value.absent(),
    String? sourceKind,
    String? month,
    String? name,
    int? amountSatang,
    Value<String?> receivedOn = const Value.absent(),
    bool? isOverride,
    bool? isCancelled,
    String? notes,
  }) => DbIncomeEntry(
    id: id ?? this.id,
    sourceTemplateId: sourceTemplateId.present
        ? sourceTemplateId.value
        : this.sourceTemplateId,
    sourceVersionId: sourceVersionId.present
        ? sourceVersionId.value
        : this.sourceVersionId,
    sourceKind: sourceKind ?? this.sourceKind,
    month: month ?? this.month,
    name: name ?? this.name,
    amountSatang: amountSatang ?? this.amountSatang,
    receivedOn: receivedOn.present ? receivedOn.value : this.receivedOn,
    isOverride: isOverride ?? this.isOverride,
    isCancelled: isCancelled ?? this.isCancelled,
    notes: notes ?? this.notes,
  );
  DbIncomeEntry copyWithCompanion(IncomeEntriesCompanion data) {
    return DbIncomeEntry(
      id: data.id.present ? data.id.value : this.id,
      sourceTemplateId: data.sourceTemplateId.present
          ? data.sourceTemplateId.value
          : this.sourceTemplateId,
      sourceVersionId: data.sourceVersionId.present
          ? data.sourceVersionId.value
          : this.sourceVersionId,
      sourceKind: data.sourceKind.present
          ? data.sourceKind.value
          : this.sourceKind,
      month: data.month.present ? data.month.value : this.month,
      name: data.name.present ? data.name.value : this.name,
      amountSatang: data.amountSatang.present
          ? data.amountSatang.value
          : this.amountSatang,
      receivedOn: data.receivedOn.present
          ? data.receivedOn.value
          : this.receivedOn,
      isOverride: data.isOverride.present
          ? data.isOverride.value
          : this.isOverride,
      isCancelled: data.isCancelled.present
          ? data.isCancelled.value
          : this.isCancelled,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DbIncomeEntry(')
          ..write('id: $id, ')
          ..write('sourceTemplateId: $sourceTemplateId, ')
          ..write('sourceVersionId: $sourceVersionId, ')
          ..write('sourceKind: $sourceKind, ')
          ..write('month: $month, ')
          ..write('name: $name, ')
          ..write('amountSatang: $amountSatang, ')
          ..write('receivedOn: $receivedOn, ')
          ..write('isOverride: $isOverride, ')
          ..write('isCancelled: $isCancelled, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourceTemplateId,
    sourceVersionId,
    sourceKind,
    month,
    name,
    amountSatang,
    receivedOn,
    isOverride,
    isCancelled,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DbIncomeEntry &&
          other.id == this.id &&
          other.sourceTemplateId == this.sourceTemplateId &&
          other.sourceVersionId == this.sourceVersionId &&
          other.sourceKind == this.sourceKind &&
          other.month == this.month &&
          other.name == this.name &&
          other.amountSatang == this.amountSatang &&
          other.receivedOn == this.receivedOn &&
          other.isOverride == this.isOverride &&
          other.isCancelled == this.isCancelled &&
          other.notes == this.notes);
}

class IncomeEntriesCompanion extends UpdateCompanion<DbIncomeEntry> {
  final Value<int> id;
  final Value<int?> sourceTemplateId;
  final Value<int?> sourceVersionId;
  final Value<String> sourceKind;
  final Value<String> month;
  final Value<String> name;
  final Value<int> amountSatang;
  final Value<String?> receivedOn;
  final Value<bool> isOverride;
  final Value<bool> isCancelled;
  final Value<String> notes;
  const IncomeEntriesCompanion({
    this.id = const Value.absent(),
    this.sourceTemplateId = const Value.absent(),
    this.sourceVersionId = const Value.absent(),
    this.sourceKind = const Value.absent(),
    this.month = const Value.absent(),
    this.name = const Value.absent(),
    this.amountSatang = const Value.absent(),
    this.receivedOn = const Value.absent(),
    this.isOverride = const Value.absent(),
    this.isCancelled = const Value.absent(),
    this.notes = const Value.absent(),
  });
  IncomeEntriesCompanion.insert({
    this.id = const Value.absent(),
    this.sourceTemplateId = const Value.absent(),
    this.sourceVersionId = const Value.absent(),
    this.sourceKind = const Value.absent(),
    required String month,
    required String name,
    required int amountSatang,
    this.receivedOn = const Value.absent(),
    this.isOverride = const Value.absent(),
    this.isCancelled = const Value.absent(),
    this.notes = const Value.absent(),
  }) : month = Value(month),
       name = Value(name),
       amountSatang = Value(amountSatang);
  static Insertable<DbIncomeEntry> custom({
    Expression<int>? id,
    Expression<int>? sourceTemplateId,
    Expression<int>? sourceVersionId,
    Expression<String>? sourceKind,
    Expression<String>? month,
    Expression<String>? name,
    Expression<int>? amountSatang,
    Expression<String>? receivedOn,
    Expression<bool>? isOverride,
    Expression<bool>? isCancelled,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceTemplateId != null) 'source_template_id': sourceTemplateId,
      if (sourceVersionId != null) 'source_version_id': sourceVersionId,
      if (sourceKind != null) 'source_kind': sourceKind,
      if (month != null) 'month': month,
      if (name != null) 'name': name,
      if (amountSatang != null) 'amount_satang': amountSatang,
      if (receivedOn != null) 'received_on': receivedOn,
      if (isOverride != null) 'is_override': isOverride,
      if (isCancelled != null) 'is_cancelled': isCancelled,
      if (notes != null) 'notes': notes,
    });
  }

  IncomeEntriesCompanion copyWith({
    Value<int>? id,
    Value<int?>? sourceTemplateId,
    Value<int?>? sourceVersionId,
    Value<String>? sourceKind,
    Value<String>? month,
    Value<String>? name,
    Value<int>? amountSatang,
    Value<String?>? receivedOn,
    Value<bool>? isOverride,
    Value<bool>? isCancelled,
    Value<String>? notes,
  }) {
    return IncomeEntriesCompanion(
      id: id ?? this.id,
      sourceTemplateId: sourceTemplateId ?? this.sourceTemplateId,
      sourceVersionId: sourceVersionId ?? this.sourceVersionId,
      sourceKind: sourceKind ?? this.sourceKind,
      month: month ?? this.month,
      name: name ?? this.name,
      amountSatang: amountSatang ?? this.amountSatang,
      receivedOn: receivedOn ?? this.receivedOn,
      isOverride: isOverride ?? this.isOverride,
      isCancelled: isCancelled ?? this.isCancelled,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sourceTemplateId.present) {
      map['source_template_id'] = Variable<int>(sourceTemplateId.value);
    }
    if (sourceVersionId.present) {
      map['source_version_id'] = Variable<int>(sourceVersionId.value);
    }
    if (sourceKind.present) {
      map['source_kind'] = Variable<String>(sourceKind.value);
    }
    if (month.present) {
      map['month'] = Variable<String>(month.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (amountSatang.present) {
      map['amount_satang'] = Variable<int>(amountSatang.value);
    }
    if (receivedOn.present) {
      map['received_on'] = Variable<String>(receivedOn.value);
    }
    if (isOverride.present) {
      map['is_override'] = Variable<bool>(isOverride.value);
    }
    if (isCancelled.present) {
      map['is_cancelled'] = Variable<bool>(isCancelled.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IncomeEntriesCompanion(')
          ..write('id: $id, ')
          ..write('sourceTemplateId: $sourceTemplateId, ')
          ..write('sourceVersionId: $sourceVersionId, ')
          ..write('sourceKind: $sourceKind, ')
          ..write('month: $month, ')
          ..write('name: $name, ')
          ..write('amountSatang: $amountSatang, ')
          ..write('receivedOn: $receivedOn, ')
          ..write('isOverride: $isOverride, ')
          ..write('isCancelled: $isCancelled, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  late final Categories categories = Categories(this);
  late final PlanTemplates planTemplates = PlanTemplates(this);
  late final PlanVersions planVersions = PlanVersions(this);
  late final ExpenseEntries expenseEntries = ExpenseEntries(this);
  late final IncomeEntries incomeEntries = IncomeEntries(this);
  late final Index expenseMonth = Index(
    'expense_month',
    'CREATE INDEX expense_month ON expense_entries (month)',
  );
  late final Index expenseUnpaid = Index(
    'expense_unpaid',
    'CREATE INDEX expense_unpaid ON expense_entries (month) WHERE paid_on IS NULL AND is_cancelled = FALSE',
  );
  late final Index incomeMonth = Index(
    'income_month',
    'CREATE INDEX income_month ON income_entries (month)',
  );
  late final Index versionTemplateMonth = Index(
    'version_template_month',
    'CREATE INDEX version_template_month ON plan_versions (template_id, from_month)',
  );
  late final Trigger categoryParentRoot = Trigger(
    'CREATE TRIGGER category_parent_root BEFORE INSERT ON categories WHEN NEW.parent_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.parent_id AND parent_id IS NULL) BEGIN SELECT RAISE (ABORT, \'category parent must be a root\');END',
    'category_parent_root',
  );
  late final Trigger categoryParentImmutable = Trigger(
    'CREATE TRIGGER category_parent_immutable BEFORE UPDATE OF parent_id ON categories WHEN NEW.parent_id IS NOT OLD.parent_id BEGIN SELECT RAISE (ABORT, \'category ownership cannot change\');END',
    'category_parent_immutable',
  );
  late final Trigger planVersionsRootInsert = Trigger(
    'CREATE TRIGGER plan_versions_root_insert BEFORE INSERT ON plan_versions WHEN NEW.category_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id AND parent_id IS NULL) BEGIN SELECT RAISE (ABORT, \'financial category must be a root\');END',
    'plan_versions_root_insert',
  );
  late final Trigger planVersionsRootUpdate = Trigger(
    'CREATE TRIGGER plan_versions_root_update BEFORE UPDATE ON plan_versions WHEN NEW.category_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id AND parent_id IS NULL) BEGIN SELECT RAISE (ABORT, \'financial category must be a root\');END',
    'plan_versions_root_update',
  );
  late final Trigger expenseEntriesRootInsert = Trigger(
    'CREATE TRIGGER expense_entries_root_insert BEFORE INSERT ON expense_entries WHEN NEW.category_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id AND parent_id IS NULL) BEGIN SELECT RAISE (ABORT, \'financial category must be a root\');END',
    'expense_entries_root_insert',
  );
  late final Trigger expenseEntriesRootUpdate = Trigger(
    'CREATE TRIGGER expense_entries_root_update BEFORE UPDATE ON expense_entries WHEN NEW.category_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM categories WHERE id = NEW.category_id AND parent_id IS NULL) BEGIN SELECT RAISE (ABORT, \'financial category must be a root\');END',
    'expense_entries_root_update',
  );
  late final Trigger versionOverlapInsert = Trigger(
    'CREATE TRIGGER version_overlap_insert BEFORE INSERT ON plan_versions WHEN NEW.is_superseded = FALSE AND EXISTS (SELECT 1 FROM plan_versions AS v WHERE v.template_id = NEW.template_id AND v.is_superseded = FALSE AND(v.until_month IS NULL OR NEW.from_month < v.until_month)AND(NEW.until_month IS NULL OR v.from_month < NEW.until_month)) BEGIN SELECT RAISE (ABORT, \'active version intervals overlap\');END',
    'version_overlap_insert',
  );
  late final Trigger versionOverlapUpdate = Trigger(
    'CREATE TRIGGER version_overlap_update BEFORE UPDATE ON plan_versions WHEN NEW.is_superseded = FALSE AND EXISTS (SELECT 1 FROM plan_versions AS v WHERE v.template_id = NEW.template_id AND v.id != NEW.id AND v.is_superseded = FALSE AND(v.until_month IS NULL OR NEW.from_month < v.until_month)AND(NEW.until_month IS NULL OR v.from_month < NEW.until_month)) BEGIN SELECT RAISE (ABORT, \'active version intervals overlap\');END',
    'version_overlap_update',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    categories,
    planTemplates,
    planVersions,
    expenseEntries,
    incomeEntries,
    expenseMonth,
    expenseUnpaid,
    incomeMonth,
    versionTemplateMonth,
    categoryParentRoot,
    categoryParentImmutable,
    planVersionsRootInsert,
    planVersionsRootUpdate,
    expenseEntriesRootInsert,
    expenseEntriesRootUpdate,
    versionOverlapInsert,
    versionOverlapUpdate,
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
        'plan_versions',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'plan_versions',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'expense_entries',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'expense_entries',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'plan_versions',
        limitUpdateKind: UpdateKind.insert,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'plan_versions',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [],
    ),
  ]);
}
