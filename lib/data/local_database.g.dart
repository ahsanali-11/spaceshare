// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_database.dart';

// ignore_for_file: type=lint
class $CachedSpacesTable extends CachedSpaces
    with TableInfo<$CachedSpacesTable, CachedSpace> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedSpacesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _ownerIdMeta =
      const VerificationMeta('ownerId');
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
      'owner_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _categoryMeta =
      const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
      'category', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _cityMeta = const VerificationMeta('city');
  @override
  late final GeneratedColumn<String> city = GeneratedColumn<String>(
      'city', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _priceMeta = const VerificationMeta('price');
  @override
  late final GeneratedColumn<double> price = GeneratedColumn<double>(
      'price', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _capacityMeta =
      const VerificationMeta('capacity');
  @override
  late final GeneratedColumn<int> capacity = GeneratedColumn<int>(
      'capacity', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _imageUrlMeta =
      const VerificationMeta('imageUrl');
  @override
  late final GeneratedColumn<String> imageUrl = GeneratedColumn<String>(
      'image_url', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _isArchivedMeta =
      const VerificationMeta('isArchived');
  @override
  late final GeneratedColumn<bool> isArchived = GeneratedColumn<bool>(
      'is_archived', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_archived" IN (0, 1))'),
      defaultValue: const Constant(false));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        ownerId,
        title,
        description,
        category,
        city,
        price,
        capacity,
        imageUrl,
        isArchived
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_spaces';
  @override
  VerificationContext validateIntegrity(Insertable<CachedSpace> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(_ownerIdMeta,
          ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta));
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta,
          category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('city')) {
      context.handle(
          _cityMeta, city.isAcceptableOrUnknown(data['city']!, _cityMeta));
    } else if (isInserting) {
      context.missing(_cityMeta);
    }
    if (data.containsKey('price')) {
      context.handle(
          _priceMeta, price.isAcceptableOrUnknown(data['price']!, _priceMeta));
    } else if (isInserting) {
      context.missing(_priceMeta);
    }
    if (data.containsKey('capacity')) {
      context.handle(_capacityMeta,
          capacity.isAcceptableOrUnknown(data['capacity']!, _capacityMeta));
    } else if (isInserting) {
      context.missing(_capacityMeta);
    }
    if (data.containsKey('image_url')) {
      context.handle(_imageUrlMeta,
          imageUrl.isAcceptableOrUnknown(data['image_url']!, _imageUrlMeta));
    }
    if (data.containsKey('is_archived')) {
      context.handle(
          _isArchivedMeta,
          isArchived.isAcceptableOrUnknown(
              data['is_archived']!, _isArchivedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedSpace map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedSpace(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      ownerId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}owner_id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description'])!,
      category: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category'])!,
      city: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}city'])!,
      price: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}price'])!,
      capacity: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}capacity'])!,
      imageUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}image_url'])!,
      isArchived: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_archived'])!,
    );
  }

  @override
  $CachedSpacesTable createAlias(String alias) {
    return $CachedSpacesTable(attachedDatabase, alias);
  }
}

class CachedSpace extends DataClass implements Insertable<CachedSpace> {
  final String id;
  final String ownerId;
  final String title;
  final String description;
  final String category;
  final String city;
  final double price;
  final int capacity;
  final String imageUrl;
  final bool isArchived;
  const CachedSpace(
      {required this.id,
      required this.ownerId,
      required this.title,
      required this.description,
      required this.category,
      required this.city,
      required this.price,
      required this.capacity,
      required this.imageUrl,
      required this.isArchived});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['owner_id'] = Variable<String>(ownerId);
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    map['category'] = Variable<String>(category);
    map['city'] = Variable<String>(city);
    map['price'] = Variable<double>(price);
    map['capacity'] = Variable<int>(capacity);
    map['image_url'] = Variable<String>(imageUrl);
    map['is_archived'] = Variable<bool>(isArchived);
    return map;
  }

  CachedSpacesCompanion toCompanion(bool nullToAbsent) {
    return CachedSpacesCompanion(
      id: Value(id),
      ownerId: Value(ownerId),
      title: Value(title),
      description: Value(description),
      category: Value(category),
      city: Value(city),
      price: Value(price),
      capacity: Value(capacity),
      imageUrl: Value(imageUrl),
      isArchived: Value(isArchived),
    );
  }

  factory CachedSpace.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedSpace(
      id: serializer.fromJson<String>(json['id']),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
      category: serializer.fromJson<String>(json['category']),
      city: serializer.fromJson<String>(json['city']),
      price: serializer.fromJson<double>(json['price']),
      capacity: serializer.fromJson<int>(json['capacity']),
      imageUrl: serializer.fromJson<String>(json['imageUrl']),
      isArchived: serializer.fromJson<bool>(json['isArchived']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ownerId': serializer.toJson<String>(ownerId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
      'category': serializer.toJson<String>(category),
      'city': serializer.toJson<String>(city),
      'price': serializer.toJson<double>(price),
      'capacity': serializer.toJson<int>(capacity),
      'imageUrl': serializer.toJson<String>(imageUrl),
      'isArchived': serializer.toJson<bool>(isArchived),
    };
  }

  CachedSpace copyWith(
          {String? id,
          String? ownerId,
          String? title,
          String? description,
          String? category,
          String? city,
          double? price,
          int? capacity,
          String? imageUrl,
          bool? isArchived}) =>
      CachedSpace(
        id: id ?? this.id,
        ownerId: ownerId ?? this.ownerId,
        title: title ?? this.title,
        description: description ?? this.description,
        category: category ?? this.category,
        city: city ?? this.city,
        price: price ?? this.price,
        capacity: capacity ?? this.capacity,
        imageUrl: imageUrl ?? this.imageUrl,
        isArchived: isArchived ?? this.isArchived,
      );
  CachedSpace copyWithCompanion(CachedSpacesCompanion data) {
    return CachedSpace(
      id: data.id.present ? data.id.value : this.id,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      title: data.title.present ? data.title.value : this.title,
      description:
          data.description.present ? data.description.value : this.description,
      category: data.category.present ? data.category.value : this.category,
      city: data.city.present ? data.city.value : this.city,
      price: data.price.present ? data.price.value : this.price,
      capacity: data.capacity.present ? data.capacity.value : this.capacity,
      imageUrl: data.imageUrl.present ? data.imageUrl.value : this.imageUrl,
      isArchived:
          data.isArchived.present ? data.isArchived.value : this.isArchived,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedSpace(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('city: $city, ')
          ..write('price: $price, ')
          ..write('capacity: $capacity, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('isArchived: $isArchived')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, ownerId, title, description, category,
      city, price, capacity, imageUrl, isArchived);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedSpace &&
          other.id == this.id &&
          other.ownerId == this.ownerId &&
          other.title == this.title &&
          other.description == this.description &&
          other.category == this.category &&
          other.city == this.city &&
          other.price == this.price &&
          other.capacity == this.capacity &&
          other.imageUrl == this.imageUrl &&
          other.isArchived == this.isArchived);
}

class CachedSpacesCompanion extends UpdateCompanion<CachedSpace> {
  final Value<String> id;
  final Value<String> ownerId;
  final Value<String> title;
  final Value<String> description;
  final Value<String> category;
  final Value<String> city;
  final Value<double> price;
  final Value<int> capacity;
  final Value<String> imageUrl;
  final Value<bool> isArchived;
  final Value<int> rowid;
  const CachedSpacesCompanion({
    this.id = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.category = const Value.absent(),
    this.city = const Value.absent(),
    this.price = const Value.absent(),
    this.capacity = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedSpacesCompanion.insert({
    required String id,
    required String ownerId,
    required String title,
    required String description,
    required String category,
    required String city,
    required double price,
    required int capacity,
    this.imageUrl = const Value.absent(),
    this.isArchived = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        ownerId = Value(ownerId),
        title = Value(title),
        description = Value(description),
        category = Value(category),
        city = Value(city),
        price = Value(price),
        capacity = Value(capacity);
  static Insertable<CachedSpace> custom({
    Expression<String>? id,
    Expression<String>? ownerId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? category,
    Expression<String>? city,
    Expression<double>? price,
    Expression<int>? capacity,
    Expression<String>? imageUrl,
    Expression<bool>? isArchived,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ownerId != null) 'owner_id': ownerId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (category != null) 'category': category,
      if (city != null) 'city': city,
      if (price != null) 'price': price,
      if (capacity != null) 'capacity': capacity,
      if (imageUrl != null) 'image_url': imageUrl,
      if (isArchived != null) 'is_archived': isArchived,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedSpacesCompanion copyWith(
      {Value<String>? id,
      Value<String>? ownerId,
      Value<String>? title,
      Value<String>? description,
      Value<String>? category,
      Value<String>? city,
      Value<double>? price,
      Value<int>? capacity,
      Value<String>? imageUrl,
      Value<bool>? isArchived,
      Value<int>? rowid}) {
    return CachedSpacesCompanion(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      city: city ?? this.city,
      price: price ?? this.price,
      capacity: capacity ?? this.capacity,
      imageUrl: imageUrl ?? this.imageUrl,
      isArchived: isArchived ?? this.isArchived,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (city.present) {
      map['city'] = Variable<String>(city.value);
    }
    if (price.present) {
      map['price'] = Variable<double>(price.value);
    }
    if (capacity.present) {
      map['capacity'] = Variable<int>(capacity.value);
    }
    if (imageUrl.present) {
      map['image_url'] = Variable<String>(imageUrl.value);
    }
    if (isArchived.present) {
      map['is_archived'] = Variable<bool>(isArchived.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedSpacesCompanion(')
          ..write('id: $id, ')
          ..write('ownerId: $ownerId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('category: $category, ')
          ..write('city: $city, ')
          ..write('price: $price, ')
          ..write('capacity: $capacity, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('isArchived: $isArchived, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalDatabase extends GeneratedDatabase {
  _$LocalDatabase(QueryExecutor e) : super(e);
  $LocalDatabaseManager get managers => $LocalDatabaseManager(this);
  late final $CachedSpacesTable cachedSpaces = $CachedSpacesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [cachedSpaces];
}

typedef $$CachedSpacesTableCreateCompanionBuilder = CachedSpacesCompanion
    Function({
  required String id,
  required String ownerId,
  required String title,
  required String description,
  required String category,
  required String city,
  required double price,
  required int capacity,
  Value<String> imageUrl,
  Value<bool> isArchived,
  Value<int> rowid,
});
typedef $$CachedSpacesTableUpdateCompanionBuilder = CachedSpacesCompanion
    Function({
  Value<String> id,
  Value<String> ownerId,
  Value<String> title,
  Value<String> description,
  Value<String> category,
  Value<String> city,
  Value<double> price,
  Value<int> capacity,
  Value<String> imageUrl,
  Value<bool> isArchived,
  Value<int> rowid,
});

class $$CachedSpacesTableFilterComposer
    extends Composer<_$LocalDatabase, $CachedSpacesTable> {
  $$CachedSpacesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ownerId => $composableBuilder(
      column: $table.ownerId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get city => $composableBuilder(
      column: $table.city, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get price => $composableBuilder(
      column: $table.price, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get capacity => $composableBuilder(
      column: $table.capacity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get imageUrl => $composableBuilder(
      column: $table.imageUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnFilters(column));
}

class $$CachedSpacesTableOrderingComposer
    extends Composer<_$LocalDatabase, $CachedSpacesTable> {
  $$CachedSpacesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ownerId => $composableBuilder(
      column: $table.ownerId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get city => $composableBuilder(
      column: $table.city, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get price => $composableBuilder(
      column: $table.price, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get capacity => $composableBuilder(
      column: $table.capacity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get imageUrl => $composableBuilder(
      column: $table.imageUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => ColumnOrderings(column));
}

class $$CachedSpacesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $CachedSpacesTable> {
  $$CachedSpacesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ownerId =>
      $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get city =>
      $composableBuilder(column: $table.city, builder: (column) => column);

  GeneratedColumn<double> get price =>
      $composableBuilder(column: $table.price, builder: (column) => column);

  GeneratedColumn<int> get capacity =>
      $composableBuilder(column: $table.capacity, builder: (column) => column);

  GeneratedColumn<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => column);

  GeneratedColumn<bool> get isArchived => $composableBuilder(
      column: $table.isArchived, builder: (column) => column);
}

class $$CachedSpacesTableTableManager extends RootTableManager<
    _$LocalDatabase,
    $CachedSpacesTable,
    CachedSpace,
    $$CachedSpacesTableFilterComposer,
    $$CachedSpacesTableOrderingComposer,
    $$CachedSpacesTableAnnotationComposer,
    $$CachedSpacesTableCreateCompanionBuilder,
    $$CachedSpacesTableUpdateCompanionBuilder,
    (
      CachedSpace,
      BaseReferences<_$LocalDatabase, $CachedSpacesTable, CachedSpace>
    ),
    CachedSpace,
    PrefetchHooks Function()> {
  $$CachedSpacesTableTableManager(_$LocalDatabase db, $CachedSpacesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedSpacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedSpacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedSpacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> ownerId = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String> description = const Value.absent(),
            Value<String> category = const Value.absent(),
            Value<String> city = const Value.absent(),
            Value<double> price = const Value.absent(),
            Value<int> capacity = const Value.absent(),
            Value<String> imageUrl = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CachedSpacesCompanion(
            id: id,
            ownerId: ownerId,
            title: title,
            description: description,
            category: category,
            city: city,
            price: price,
            capacity: capacity,
            imageUrl: imageUrl,
            isArchived: isArchived,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String ownerId,
            required String title,
            required String description,
            required String category,
            required String city,
            required double price,
            required int capacity,
            Value<String> imageUrl = const Value.absent(),
            Value<bool> isArchived = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              CachedSpacesCompanion.insert(
            id: id,
            ownerId: ownerId,
            title: title,
            description: description,
            category: category,
            city: city,
            price: price,
            capacity: capacity,
            imageUrl: imageUrl,
            isArchived: isArchived,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$CachedSpacesTable, CachedSpace>(table),
                    BaseReferences<_$LocalDatabase, $CachedSpacesTable,
                        CachedSpace>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CachedSpacesTableProcessedTableManager = ProcessedTableManager<
    _$LocalDatabase,
    $CachedSpacesTable,
    CachedSpace,
    $$CachedSpacesTableFilterComposer,
    $$CachedSpacesTableOrderingComposer,
    $$CachedSpacesTableAnnotationComposer,
    $$CachedSpacesTableCreateCompanionBuilder,
    $$CachedSpacesTableUpdateCompanionBuilder,
    (
      CachedSpace,
      BaseReferences<_$LocalDatabase, $CachedSpacesTable, CachedSpace>
    ),
    CachedSpace,
    PrefetchHooks Function()>;

class $LocalDatabaseManager {
  final _$LocalDatabase _db;
  $LocalDatabaseManager(this._db);
  $$CachedSpacesTableTableManager get cachedSpaces =>
      $$CachedSpacesTableTableManager(_db, _db.cachedSpaces);
}
