// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $EquipmentTableTable extends EquipmentTable
    with TableInfo<$EquipmentTableTable, EquipmentTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EquipmentTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _unitNameMeta =
      const VerificationMeta('unitName');
  @override
  late final GeneratedColumn<String> unitName = GeneratedColumn<String>(
      'unit_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
      'brand', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _roomMeta = const VerificationMeta('room');
  @override
  late final GeneratedColumn<String> room = GeneratedColumn<String>(
      'room', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _cabinetMeta =
      const VerificationMeta('cabinet');
  @override
  late final GeneratedColumn<String> cabinet = GeneratedColumn<String>(
      'cabinet', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
      'is_active', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        unitName,
        brand,
        description,
        room,
        cabinet,
        isActive,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'equipment_table';
  @override
  VerificationContext validateIntegrity(Insertable<EquipmentTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('unit_name')) {
      context.handle(_unitNameMeta,
          unitName.isAcceptableOrUnknown(data['unit_name']!, _unitNameMeta));
    } else if (isInserting) {
      context.missing(_unitNameMeta);
    }
    if (data.containsKey('brand')) {
      context.handle(
          _brandMeta, brand.isAcceptableOrUnknown(data['brand']!, _brandMeta));
    } else if (isInserting) {
      context.missing(_brandMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('room')) {
      context.handle(
          _roomMeta, room.isAcceptableOrUnknown(data['room']!, _roomMeta));
    } else if (isInserting) {
      context.missing(_roomMeta);
    }
    if (data.containsKey('cabinet')) {
      context.handle(_cabinetMeta,
          cabinet.isAcceptableOrUnknown(data['cabinet']!, _cabinetMeta));
    } else if (isInserting) {
      context.missing(_cabinetMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EquipmentTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EquipmentTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      unitName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}unit_name'])!,
      brand: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}brand'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      room: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}room'])!,
      cabinet: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cabinet'])!,
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_active'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at']),
    );
  }

  @override
  $EquipmentTableTable createAlias(String alias) {
    return $EquipmentTableTable(attachedDatabase, alias);
  }
}

class EquipmentTableData extends DataClass
    implements Insertable<EquipmentTableData> {
  final int id;
  final String unitName;
  final String brand;
  final String? description;
  final String room;
  final String cabinet;
  final int isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  const EquipmentTableData(
      {required this.id,
      required this.unitName,
      required this.brand,
      this.description,
      required this.room,
      required this.cabinet,
      required this.isActive,
      this.createdAt,
      this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['unit_name'] = Variable<String>(unitName);
    map['brand'] = Variable<String>(brand);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['room'] = Variable<String>(room);
    map['cabinet'] = Variable<String>(cabinet);
    map['is_active'] = Variable<int>(isActive);
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    return map;
  }

  EquipmentTableCompanion toCompanion(bool nullToAbsent) {
    return EquipmentTableCompanion(
      id: Value(id),
      unitName: Value(unitName),
      brand: Value(brand),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      room: Value(room),
      cabinet: Value(cabinet),
      isActive: Value(isActive),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory EquipmentTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EquipmentTableData(
      id: serializer.fromJson<int>(json['id']),
      unitName: serializer.fromJson<String>(json['unitName']),
      brand: serializer.fromJson<String>(json['brand']),
      description: serializer.fromJson<String?>(json['description']),
      room: serializer.fromJson<String>(json['room']),
      cabinet: serializer.fromJson<String>(json['cabinet']),
      isActive: serializer.fromJson<int>(json['isActive']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'unitName': serializer.toJson<String>(unitName),
      'brand': serializer.toJson<String>(brand),
      'description': serializer.toJson<String?>(description),
      'room': serializer.toJson<String>(room),
      'cabinet': serializer.toJson<String>(cabinet),
      'isActive': serializer.toJson<int>(isActive),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
    };
  }

  EquipmentTableData copyWith(
          {int? id,
          String? unitName,
          String? brand,
          Value<String?> description = const Value.absent(),
          String? room,
          String? cabinet,
          int? isActive,
          Value<DateTime?> createdAt = const Value.absent(),
          Value<DateTime?> updatedAt = const Value.absent()}) =>
      EquipmentTableData(
        id: id ?? this.id,
        unitName: unitName ?? this.unitName,
        brand: brand ?? this.brand,
        description: description.present ? description.value : this.description,
        room: room ?? this.room,
        cabinet: cabinet ?? this.cabinet,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
      );
  EquipmentTableData copyWithCompanion(EquipmentTableCompanion data) {
    return EquipmentTableData(
      id: data.id.present ? data.id.value : this.id,
      unitName: data.unitName.present ? data.unitName.value : this.unitName,
      brand: data.brand.present ? data.brand.value : this.brand,
      description:
          data.description.present ? data.description.value : this.description,
      room: data.room.present ? data.room.value : this.room,
      cabinet: data.cabinet.present ? data.cabinet.value : this.cabinet,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EquipmentTableData(')
          ..write('id: $id, ')
          ..write('unitName: $unitName, ')
          ..write('brand: $brand, ')
          ..write('description: $description, ')
          ..write('room: $room, ')
          ..write('cabinet: $cabinet, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, unitName, brand, description, room,
      cabinet, isActive, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EquipmentTableData &&
          other.id == this.id &&
          other.unitName == this.unitName &&
          other.brand == this.brand &&
          other.description == this.description &&
          other.room == this.room &&
          other.cabinet == this.cabinet &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class EquipmentTableCompanion extends UpdateCompanion<EquipmentTableData> {
  final Value<int> id;
  final Value<String> unitName;
  final Value<String> brand;
  final Value<String?> description;
  final Value<String> room;
  final Value<String> cabinet;
  final Value<int> isActive;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  const EquipmentTableCompanion({
    this.id = const Value.absent(),
    this.unitName = const Value.absent(),
    this.brand = const Value.absent(),
    this.description = const Value.absent(),
    this.room = const Value.absent(),
    this.cabinet = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  EquipmentTableCompanion.insert({
    this.id = const Value.absent(),
    required String unitName,
    required String brand,
    this.description = const Value.absent(),
    required String room,
    required String cabinet,
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  })  : unitName = Value(unitName),
        brand = Value(brand),
        room = Value(room),
        cabinet = Value(cabinet);
  static Insertable<EquipmentTableData> custom({
    Expression<int>? id,
    Expression<String>? unitName,
    Expression<String>? brand,
    Expression<String>? description,
    Expression<String>? room,
    Expression<String>? cabinet,
    Expression<int>? isActive,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (unitName != null) 'unit_name': unitName,
      if (brand != null) 'brand': brand,
      if (description != null) 'description': description,
      if (room != null) 'room': room,
      if (cabinet != null) 'cabinet': cabinet,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  EquipmentTableCompanion copyWith(
      {Value<int>? id,
      Value<String>? unitName,
      Value<String>? brand,
      Value<String?>? description,
      Value<String>? room,
      Value<String>? cabinet,
      Value<int>? isActive,
      Value<DateTime?>? createdAt,
      Value<DateTime?>? updatedAt}) {
    return EquipmentTableCompanion(
      id: id ?? this.id,
      unitName: unitName ?? this.unitName,
      brand: brand ?? this.brand,
      description: description ?? this.description,
      room: room ?? this.room,
      cabinet: cabinet ?? this.cabinet,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (unitName.present) {
      map['unit_name'] = Variable<String>(unitName.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (room.present) {
      map['room'] = Variable<String>(room.value);
    }
    if (cabinet.present) {
      map['cabinet'] = Variable<String>(cabinet.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EquipmentTableCompanion(')
          ..write('id: $id, ')
          ..write('unitName: $unitName, ')
          ..write('brand: $brand, ')
          ..write('description: $description, ')
          ..write('room: $room, ')
          ..write('cabinet: $cabinet, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $ActivityLogTableTable extends ActivityLogTable
    with TableInfo<$ActivityLogTableTable, ActivityLogTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActivityLogTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _equipmentIdMeta =
      const VerificationMeta('equipmentId');
  @override
  late final GeneratedColumn<int> equipmentId = GeneratedColumn<int>(
      'equipment_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _unitNameMeta =
      const VerificationMeta('unitName');
  @override
  late final GeneratedColumn<String> unitName = GeneratedColumn<String>(
      'unit_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
      'brand', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _actionTypeMeta =
      const VerificationMeta('actionType');
  @override
  late final GeneratedColumn<String> actionType = GeneratedColumn<String>(
      'action_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _roomMeta = const VerificationMeta('room');
  @override
  late final GeneratedColumn<String> room = GeneratedColumn<String>(
      'room', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _cabinetMeta =
      const VerificationMeta('cabinet');
  @override
  late final GeneratedColumn<String> cabinet = GeneratedColumn<String>(
      'cabinet', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _performedAtMeta =
      const VerificationMeta('performedAt');
  @override
  late final GeneratedColumn<DateTime> performedAt = GeneratedColumn<DateTime>(
      'performed_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _performedByMeta =
      const VerificationMeta('performedBy');
  @override
  late final GeneratedColumn<String> performedBy = GeneratedColumn<String>(
      'performed_by', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _detailsMeta =
      const VerificationMeta('details');
  @override
  late final GeneratedColumn<String> details = GeneratedColumn<String>(
      'details', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        equipmentId,
        unitName,
        brand,
        actionType,
        room,
        cabinet,
        performedAt,
        performedBy,
        details
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'activity_log_table';
  @override
  VerificationContext validateIntegrity(
      Insertable<ActivityLogTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('equipment_id')) {
      context.handle(
          _equipmentIdMeta,
          equipmentId.isAcceptableOrUnknown(
              data['equipment_id']!, _equipmentIdMeta));
    }
    if (data.containsKey('unit_name')) {
      context.handle(_unitNameMeta,
          unitName.isAcceptableOrUnknown(data['unit_name']!, _unitNameMeta));
    }
    if (data.containsKey('brand')) {
      context.handle(
          _brandMeta, brand.isAcceptableOrUnknown(data['brand']!, _brandMeta));
    }
    if (data.containsKey('action_type')) {
      context.handle(
          _actionTypeMeta,
          actionType.isAcceptableOrUnknown(
              data['action_type']!, _actionTypeMeta));
    } else if (isInserting) {
      context.missing(_actionTypeMeta);
    }
    if (data.containsKey('room')) {
      context.handle(
          _roomMeta, room.isAcceptableOrUnknown(data['room']!, _roomMeta));
    }
    if (data.containsKey('cabinet')) {
      context.handle(_cabinetMeta,
          cabinet.isAcceptableOrUnknown(data['cabinet']!, _cabinetMeta));
    }
    if (data.containsKey('performed_at')) {
      context.handle(
          _performedAtMeta,
          performedAt.isAcceptableOrUnknown(
              data['performed_at']!, _performedAtMeta));
    }
    if (data.containsKey('performed_by')) {
      context.handle(
          _performedByMeta,
          performedBy.isAcceptableOrUnknown(
              data['performed_by']!, _performedByMeta));
    }
    if (data.containsKey('details')) {
      context.handle(_detailsMeta,
          details.isAcceptableOrUnknown(data['details']!, _detailsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ActivityLogTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActivityLogTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      equipmentId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}equipment_id']),
      unitName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}unit_name']),
      brand: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}brand']),
      actionType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}action_type'])!,
      room: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}room']),
      cabinet: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cabinet']),
      performedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}performed_at']),
      performedBy: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}performed_by']),
      details: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}details']),
    );
  }

  @override
  $ActivityLogTableTable createAlias(String alias) {
    return $ActivityLogTableTable(attachedDatabase, alias);
  }
}

class ActivityLogTableData extends DataClass
    implements Insertable<ActivityLogTableData> {
  final int id;
  final int? equipmentId;
  final String? unitName;
  final String? brand;
  final String actionType;
  final String? room;
  final String? cabinet;
  final DateTime? performedAt;
  final String? performedBy;
  final String? details;
  const ActivityLogTableData(
      {required this.id,
      this.equipmentId,
      this.unitName,
      this.brand,
      required this.actionType,
      this.room,
      this.cabinet,
      this.performedAt,
      this.performedBy,
      this.details});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || equipmentId != null) {
      map['equipment_id'] = Variable<int>(equipmentId);
    }
    if (!nullToAbsent || unitName != null) {
      map['unit_name'] = Variable<String>(unitName);
    }
    if (!nullToAbsent || brand != null) {
      map['brand'] = Variable<String>(brand);
    }
    map['action_type'] = Variable<String>(actionType);
    if (!nullToAbsent || room != null) {
      map['room'] = Variable<String>(room);
    }
    if (!nullToAbsent || cabinet != null) {
      map['cabinet'] = Variable<String>(cabinet);
    }
    if (!nullToAbsent || performedAt != null) {
      map['performed_at'] = Variable<DateTime>(performedAt);
    }
    if (!nullToAbsent || performedBy != null) {
      map['performed_by'] = Variable<String>(performedBy);
    }
    if (!nullToAbsent || details != null) {
      map['details'] = Variable<String>(details);
    }
    return map;
  }

  ActivityLogTableCompanion toCompanion(bool nullToAbsent) {
    return ActivityLogTableCompanion(
      id: Value(id),
      equipmentId: equipmentId == null && nullToAbsent
          ? const Value.absent()
          : Value(equipmentId),
      unitName: unitName == null && nullToAbsent
          ? const Value.absent()
          : Value(unitName),
      brand:
          brand == null && nullToAbsent ? const Value.absent() : Value(brand),
      actionType: Value(actionType),
      room: room == null && nullToAbsent ? const Value.absent() : Value(room),
      cabinet: cabinet == null && nullToAbsent
          ? const Value.absent()
          : Value(cabinet),
      performedAt: performedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(performedAt),
      performedBy: performedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(performedBy),
      details: details == null && nullToAbsent
          ? const Value.absent()
          : Value(details),
    );
  }

  factory ActivityLogTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActivityLogTableData(
      id: serializer.fromJson<int>(json['id']),
      equipmentId: serializer.fromJson<int?>(json['equipmentId']),
      unitName: serializer.fromJson<String?>(json['unitName']),
      brand: serializer.fromJson<String?>(json['brand']),
      actionType: serializer.fromJson<String>(json['actionType']),
      room: serializer.fromJson<String?>(json['room']),
      cabinet: serializer.fromJson<String?>(json['cabinet']),
      performedAt: serializer.fromJson<DateTime?>(json['performedAt']),
      performedBy: serializer.fromJson<String?>(json['performedBy']),
      details: serializer.fromJson<String?>(json['details']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'equipmentId': serializer.toJson<int?>(equipmentId),
      'unitName': serializer.toJson<String?>(unitName),
      'brand': serializer.toJson<String?>(brand),
      'actionType': serializer.toJson<String>(actionType),
      'room': serializer.toJson<String?>(room),
      'cabinet': serializer.toJson<String?>(cabinet),
      'performedAt': serializer.toJson<DateTime?>(performedAt),
      'performedBy': serializer.toJson<String?>(performedBy),
      'details': serializer.toJson<String?>(details),
    };
  }

  ActivityLogTableData copyWith(
          {int? id,
          Value<int?> equipmentId = const Value.absent(),
          Value<String?> unitName = const Value.absent(),
          Value<String?> brand = const Value.absent(),
          String? actionType,
          Value<String?> room = const Value.absent(),
          Value<String?> cabinet = const Value.absent(),
          Value<DateTime?> performedAt = const Value.absent(),
          Value<String?> performedBy = const Value.absent(),
          Value<String?> details = const Value.absent()}) =>
      ActivityLogTableData(
        id: id ?? this.id,
        equipmentId: equipmentId.present ? equipmentId.value : this.equipmentId,
        unitName: unitName.present ? unitName.value : this.unitName,
        brand: brand.present ? brand.value : this.brand,
        actionType: actionType ?? this.actionType,
        room: room.present ? room.value : this.room,
        cabinet: cabinet.present ? cabinet.value : this.cabinet,
        performedAt: performedAt.present ? performedAt.value : this.performedAt,
        performedBy: performedBy.present ? performedBy.value : this.performedBy,
        details: details.present ? details.value : this.details,
      );
  ActivityLogTableData copyWithCompanion(ActivityLogTableCompanion data) {
    return ActivityLogTableData(
      id: data.id.present ? data.id.value : this.id,
      equipmentId:
          data.equipmentId.present ? data.equipmentId.value : this.equipmentId,
      unitName: data.unitName.present ? data.unitName.value : this.unitName,
      brand: data.brand.present ? data.brand.value : this.brand,
      actionType:
          data.actionType.present ? data.actionType.value : this.actionType,
      room: data.room.present ? data.room.value : this.room,
      cabinet: data.cabinet.present ? data.cabinet.value : this.cabinet,
      performedAt:
          data.performedAt.present ? data.performedAt.value : this.performedAt,
      performedBy:
          data.performedBy.present ? data.performedBy.value : this.performedBy,
      details: data.details.present ? data.details.value : this.details,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActivityLogTableData(')
          ..write('id: $id, ')
          ..write('equipmentId: $equipmentId, ')
          ..write('unitName: $unitName, ')
          ..write('brand: $brand, ')
          ..write('actionType: $actionType, ')
          ..write('room: $room, ')
          ..write('cabinet: $cabinet, ')
          ..write('performedAt: $performedAt, ')
          ..write('performedBy: $performedBy, ')
          ..write('details: $details')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, equipmentId, unitName, brand, actionType,
      room, cabinet, performedAt, performedBy, details);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActivityLogTableData &&
          other.id == this.id &&
          other.equipmentId == this.equipmentId &&
          other.unitName == this.unitName &&
          other.brand == this.brand &&
          other.actionType == this.actionType &&
          other.room == this.room &&
          other.cabinet == this.cabinet &&
          other.performedAt == this.performedAt &&
          other.performedBy == this.performedBy &&
          other.details == this.details);
}

class ActivityLogTableCompanion extends UpdateCompanion<ActivityLogTableData> {
  final Value<int> id;
  final Value<int?> equipmentId;
  final Value<String?> unitName;
  final Value<String?> brand;
  final Value<String> actionType;
  final Value<String?> room;
  final Value<String?> cabinet;
  final Value<DateTime?> performedAt;
  final Value<String?> performedBy;
  final Value<String?> details;
  const ActivityLogTableCompanion({
    this.id = const Value.absent(),
    this.equipmentId = const Value.absent(),
    this.unitName = const Value.absent(),
    this.brand = const Value.absent(),
    this.actionType = const Value.absent(),
    this.room = const Value.absent(),
    this.cabinet = const Value.absent(),
    this.performedAt = const Value.absent(),
    this.performedBy = const Value.absent(),
    this.details = const Value.absent(),
  });
  ActivityLogTableCompanion.insert({
    this.id = const Value.absent(),
    this.equipmentId = const Value.absent(),
    this.unitName = const Value.absent(),
    this.brand = const Value.absent(),
    required String actionType,
    this.room = const Value.absent(),
    this.cabinet = const Value.absent(),
    this.performedAt = const Value.absent(),
    this.performedBy = const Value.absent(),
    this.details = const Value.absent(),
  }) : actionType = Value(actionType);
  static Insertable<ActivityLogTableData> custom({
    Expression<int>? id,
    Expression<int>? equipmentId,
    Expression<String>? unitName,
    Expression<String>? brand,
    Expression<String>? actionType,
    Expression<String>? room,
    Expression<String>? cabinet,
    Expression<DateTime>? performedAt,
    Expression<String>? performedBy,
    Expression<String>? details,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (equipmentId != null) 'equipment_id': equipmentId,
      if (unitName != null) 'unit_name': unitName,
      if (brand != null) 'brand': brand,
      if (actionType != null) 'action_type': actionType,
      if (room != null) 'room': room,
      if (cabinet != null) 'cabinet': cabinet,
      if (performedAt != null) 'performed_at': performedAt,
      if (performedBy != null) 'performed_by': performedBy,
      if (details != null) 'details': details,
    });
  }

  ActivityLogTableCompanion copyWith(
      {Value<int>? id,
      Value<int?>? equipmentId,
      Value<String?>? unitName,
      Value<String?>? brand,
      Value<String>? actionType,
      Value<String?>? room,
      Value<String?>? cabinet,
      Value<DateTime?>? performedAt,
      Value<String?>? performedBy,
      Value<String?>? details}) {
    return ActivityLogTableCompanion(
      id: id ?? this.id,
      equipmentId: equipmentId ?? this.equipmentId,
      unitName: unitName ?? this.unitName,
      brand: brand ?? this.brand,
      actionType: actionType ?? this.actionType,
      room: room ?? this.room,
      cabinet: cabinet ?? this.cabinet,
      performedAt: performedAt ?? this.performedAt,
      performedBy: performedBy ?? this.performedBy,
      details: details ?? this.details,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (equipmentId.present) {
      map['equipment_id'] = Variable<int>(equipmentId.value);
    }
    if (unitName.present) {
      map['unit_name'] = Variable<String>(unitName.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (actionType.present) {
      map['action_type'] = Variable<String>(actionType.value);
    }
    if (room.present) {
      map['room'] = Variable<String>(room.value);
    }
    if (cabinet.present) {
      map['cabinet'] = Variable<String>(cabinet.value);
    }
    if (performedAt.present) {
      map['performed_at'] = Variable<DateTime>(performedAt.value);
    }
    if (performedBy.present) {
      map['performed_by'] = Variable<String>(performedBy.value);
    }
    if (details.present) {
      map['details'] = Variable<String>(details.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActivityLogTableCompanion(')
          ..write('id: $id, ')
          ..write('equipmentId: $equipmentId, ')
          ..write('unitName: $unitName, ')
          ..write('brand: $brand, ')
          ..write('actionType: $actionType, ')
          ..write('room: $room, ')
          ..write('cabinet: $cabinet, ')
          ..write('performedAt: $performedAt, ')
          ..write('performedBy: $performedBy, ')
          ..write('details: $details')
          ..write(')'))
        .toString();
  }
}

class $RoomTableTable extends RoomTable
    with TableInfo<$RoomTableTable, RoomTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RoomTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _floorMeta = const VerificationMeta('floor');
  @override
  late final GeneratedColumn<String> floor = GeneratedColumn<String>(
      'floor', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _descriptionMeta =
      const VerificationMeta('description');
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
      'description', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _slotCountMeta =
      const VerificationMeta('slotCount');
  @override
  late final GeneratedColumn<int> slotCount = GeneratedColumn<int>(
      'slot_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _occupiedSlotsMeta =
      const VerificationMeta('occupiedSlots');
  @override
  late final GeneratedColumn<int> occupiedSlots = GeneratedColumn<int>(
      'occupied_slots', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
      'is_active', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  List<GeneratedColumn> get $columns =>
      [id, name, floor, description, slotCount, occupiedSlots, isActive];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'room_table';
  @override
  VerificationContext validateIntegrity(Insertable<RoomTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('floor')) {
      context.handle(
          _floorMeta, floor.isAcceptableOrUnknown(data['floor']!, _floorMeta));
    }
    if (data.containsKey('description')) {
      context.handle(
          _descriptionMeta,
          description.isAcceptableOrUnknown(
              data['description']!, _descriptionMeta));
    }
    if (data.containsKey('slot_count')) {
      context.handle(_slotCountMeta,
          slotCount.isAcceptableOrUnknown(data['slot_count']!, _slotCountMeta));
    }
    if (data.containsKey('occupied_slots')) {
      context.handle(
          _occupiedSlotsMeta,
          occupiedSlots.isAcceptableOrUnknown(
              data['occupied_slots']!, _occupiedSlotsMeta));
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RoomTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RoomTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      floor: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}floor'])!,
      description: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}description']),
      slotCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}slot_count'])!,
      occupiedSlots: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}occupied_slots'])!,
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_active'])!,
    );
  }

  @override
  $RoomTableTable createAlias(String alias) {
    return $RoomTableTable(attachedDatabase, alias);
  }
}

class RoomTableData extends DataClass implements Insertable<RoomTableData> {
  final int id;
  final String name;
  final String floor;
  final String? description;
  final int slotCount;
  final int occupiedSlots;
  final int isActive;
  const RoomTableData(
      {required this.id,
      required this.name,
      required this.floor,
      this.description,
      required this.slotCount,
      required this.occupiedSlots,
      required this.isActive});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['floor'] = Variable<String>(floor);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['slot_count'] = Variable<int>(slotCount);
    map['occupied_slots'] = Variable<int>(occupiedSlots);
    map['is_active'] = Variable<int>(isActive);
    return map;
  }

  RoomTableCompanion toCompanion(bool nullToAbsent) {
    return RoomTableCompanion(
      id: Value(id),
      name: Value(name),
      floor: Value(floor),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      slotCount: Value(slotCount),
      occupiedSlots: Value(occupiedSlots),
      isActive: Value(isActive),
    );
  }

  factory RoomTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RoomTableData(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      floor: serializer.fromJson<String>(json['floor']),
      description: serializer.fromJson<String?>(json['description']),
      slotCount: serializer.fromJson<int>(json['slotCount']),
      occupiedSlots: serializer.fromJson<int>(json['occupiedSlots']),
      isActive: serializer.fromJson<int>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'floor': serializer.toJson<String>(floor),
      'description': serializer.toJson<String?>(description),
      'slotCount': serializer.toJson<int>(slotCount),
      'occupiedSlots': serializer.toJson<int>(occupiedSlots),
      'isActive': serializer.toJson<int>(isActive),
    };
  }

  RoomTableData copyWith(
          {int? id,
          String? name,
          String? floor,
          Value<String?> description = const Value.absent(),
          int? slotCount,
          int? occupiedSlots,
          int? isActive}) =>
      RoomTableData(
        id: id ?? this.id,
        name: name ?? this.name,
        floor: floor ?? this.floor,
        description: description.present ? description.value : this.description,
        slotCount: slotCount ?? this.slotCount,
        occupiedSlots: occupiedSlots ?? this.occupiedSlots,
        isActive: isActive ?? this.isActive,
      );
  RoomTableData copyWithCompanion(RoomTableCompanion data) {
    return RoomTableData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      floor: data.floor.present ? data.floor.value : this.floor,
      description:
          data.description.present ? data.description.value : this.description,
      slotCount: data.slotCount.present ? data.slotCount.value : this.slotCount,
      occupiedSlots: data.occupiedSlots.present
          ? data.occupiedSlots.value
          : this.occupiedSlots,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RoomTableData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('floor: $floor, ')
          ..write('description: $description, ')
          ..write('slotCount: $slotCount, ')
          ..write('occupiedSlots: $occupiedSlots, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, name, floor, description, slotCount, occupiedSlots, isActive);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RoomTableData &&
          other.id == this.id &&
          other.name == this.name &&
          other.floor == this.floor &&
          other.description == this.description &&
          other.slotCount == this.slotCount &&
          other.occupiedSlots == this.occupiedSlots &&
          other.isActive == this.isActive);
}

class RoomTableCompanion extends UpdateCompanion<RoomTableData> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> floor;
  final Value<String?> description;
  final Value<int> slotCount;
  final Value<int> occupiedSlots;
  final Value<int> isActive;
  const RoomTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.floor = const Value.absent(),
    this.description = const Value.absent(),
    this.slotCount = const Value.absent(),
    this.occupiedSlots = const Value.absent(),
    this.isActive = const Value.absent(),
  });
  RoomTableCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.floor = const Value.absent(),
    this.description = const Value.absent(),
    this.slotCount = const Value.absent(),
    this.occupiedSlots = const Value.absent(),
    this.isActive = const Value.absent(),
  }) : name = Value(name);
  static Insertable<RoomTableData> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? floor,
    Expression<String>? description,
    Expression<int>? slotCount,
    Expression<int>? occupiedSlots,
    Expression<int>? isActive,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (floor != null) 'floor': floor,
      if (description != null) 'description': description,
      if (slotCount != null) 'slot_count': slotCount,
      if (occupiedSlots != null) 'occupied_slots': occupiedSlots,
      if (isActive != null) 'is_active': isActive,
    });
  }

  RoomTableCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<String>? floor,
      Value<String?>? description,
      Value<int>? slotCount,
      Value<int>? occupiedSlots,
      Value<int>? isActive}) {
    return RoomTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      floor: floor ?? this.floor,
      description: description ?? this.description,
      slotCount: slotCount ?? this.slotCount,
      occupiedSlots: occupiedSlots ?? this.occupiedSlots,
      isActive: isActive ?? this.isActive,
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
    if (floor.present) {
      map['floor'] = Variable<String>(floor.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (slotCount.present) {
      map['slot_count'] = Variable<int>(slotCount.value);
    }
    if (occupiedSlots.present) {
      map['occupied_slots'] = Variable<int>(occupiedSlots.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RoomTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('floor: $floor, ')
          ..write('description: $description, ')
          ..write('slotCount: $slotCount, ')
          ..write('occupiedSlots: $occupiedSlots, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }
}

class $InventoryLogTableTable extends InventoryLogTable
    with TableInfo<$InventoryLogTableTable, InventoryLogTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $InventoryLogTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _equipmentIdMeta =
      const VerificationMeta('equipmentId');
  @override
  late final GeneratedColumn<int> equipmentId = GeneratedColumn<int>(
      'equipment_id', aliasedName, true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES equipment_table (id) ON DELETE SET NULL'));
  static const VerificationMeta _unitNameMeta =
      const VerificationMeta('unitName');
  @override
  late final GeneratedColumn<String> unitName = GeneratedColumn<String>(
      'unit_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
      'brand', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _quantityMeta =
      const VerificationMeta('quantity');
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
      'quantity', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _roomIdMeta = const VerificationMeta('roomId');
  @override
  late final GeneratedColumn<int> roomId = GeneratedColumn<int>(
      'room_id', aliasedName, true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES room_table (id) ON DELETE SET NULL'));
  static const VerificationMeta _rackSlotMeta =
      const VerificationMeta('rackSlot');
  @override
  late final GeneratedColumn<String> rackSlot = GeneratedColumn<String>(
      'rack_slot', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _loggedAtMeta =
      const VerificationMeta('loggedAt');
  @override
  late final GeneratedColumn<DateTime> loggedAt = GeneratedColumn<DateTime>(
      'logged_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _loggedByMeta =
      const VerificationMeta('loggedBy');
  @override
  late final GeneratedColumn<String> loggedBy = GeneratedColumn<String>(
      'logged_by', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _portCountMeta =
      const VerificationMeta('portCount');
  @override
  late final GeneratedColumn<int> portCount = GeneratedColumn<int>(
      'port_count', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        equipmentId,
        unitName,
        brand,
        quantity,
        roomId,
        rackSlot,
        loggedAt,
        loggedBy,
        portCount,
        notes
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'inventory_log_table';
  @override
  VerificationContext validateIntegrity(
      Insertable<InventoryLogTableData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('equipment_id')) {
      context.handle(
          _equipmentIdMeta,
          equipmentId.isAcceptableOrUnknown(
              data['equipment_id']!, _equipmentIdMeta));
    }
    if (data.containsKey('unit_name')) {
      context.handle(_unitNameMeta,
          unitName.isAcceptableOrUnknown(data['unit_name']!, _unitNameMeta));
    }
    if (data.containsKey('brand')) {
      context.handle(
          _brandMeta, brand.isAcceptableOrUnknown(data['brand']!, _brandMeta));
    }
    if (data.containsKey('quantity')) {
      context.handle(_quantityMeta,
          quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta));
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('room_id')) {
      context.handle(_roomIdMeta,
          roomId.isAcceptableOrUnknown(data['room_id']!, _roomIdMeta));
    }
    if (data.containsKey('rack_slot')) {
      context.handle(_rackSlotMeta,
          rackSlot.isAcceptableOrUnknown(data['rack_slot']!, _rackSlotMeta));
    }
    if (data.containsKey('logged_at')) {
      context.handle(_loggedAtMeta,
          loggedAt.isAcceptableOrUnknown(data['logged_at']!, _loggedAtMeta));
    }
    if (data.containsKey('logged_by')) {
      context.handle(_loggedByMeta,
          loggedBy.isAcceptableOrUnknown(data['logged_by']!, _loggedByMeta));
    }
    if (data.containsKey('port_count')) {
      context.handle(_portCountMeta,
          portCount.isAcceptableOrUnknown(data['port_count']!, _portCountMeta));
    } else if (isInserting) {
      context.missing(_portCountMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  InventoryLogTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return InventoryLogTableData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      equipmentId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}equipment_id']),
      unitName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}unit_name']),
      brand: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}brand']),
      quantity: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}quantity'])!,
      roomId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}room_id']),
      rackSlot: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}rack_slot']),
      loggedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}logged_at']),
      loggedBy: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}logged_by']),
      portCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}port_count'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
    );
  }

  @override
  $InventoryLogTableTable createAlias(String alias) {
    return $InventoryLogTableTable(attachedDatabase, alias);
  }
}

class InventoryLogTableData extends DataClass
    implements Insertable<InventoryLogTableData> {
  final int id;
  final int? equipmentId;
  final String? unitName;
  final String? brand;
  final int quantity;
  final int? roomId;
  final String? rackSlot;
  final DateTime? loggedAt;
  final String? loggedBy;
  final int portCount;
  final String? notes;
  const InventoryLogTableData(
      {required this.id,
      this.equipmentId,
      this.unitName,
      this.brand,
      required this.quantity,
      this.roomId,
      this.rackSlot,
      this.loggedAt,
      this.loggedBy,
      required this.portCount,
      this.notes});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || equipmentId != null) {
      map['equipment_id'] = Variable<int>(equipmentId);
    }
    if (!nullToAbsent || unitName != null) {
      map['unit_name'] = Variable<String>(unitName);
    }
    if (!nullToAbsent || brand != null) {
      map['brand'] = Variable<String>(brand);
    }
    map['quantity'] = Variable<int>(quantity);
    if (!nullToAbsent || roomId != null) {
      map['room_id'] = Variable<int>(roomId);
    }
    if (!nullToAbsent || rackSlot != null) {
      map['rack_slot'] = Variable<String>(rackSlot);
    }
    if (!nullToAbsent || loggedAt != null) {
      map['logged_at'] = Variable<DateTime>(loggedAt);
    }
    if (!nullToAbsent || loggedBy != null) {
      map['logged_by'] = Variable<String>(loggedBy);
    }
    map['port_count'] = Variable<int>(portCount);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  InventoryLogTableCompanion toCompanion(bool nullToAbsent) {
    return InventoryLogTableCompanion(
      id: Value(id),
      equipmentId: equipmentId == null && nullToAbsent
          ? const Value.absent()
          : Value(equipmentId),
      unitName: unitName == null && nullToAbsent
          ? const Value.absent()
          : Value(unitName),
      brand:
          brand == null && nullToAbsent ? const Value.absent() : Value(brand),
      quantity: Value(quantity),
      roomId:
          roomId == null && nullToAbsent ? const Value.absent() : Value(roomId),
      rackSlot: rackSlot == null && nullToAbsent
          ? const Value.absent()
          : Value(rackSlot),
      loggedAt: loggedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedAt),
      loggedBy: loggedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(loggedBy),
      portCount: Value(portCount),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
    );
  }

  factory InventoryLogTableData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return InventoryLogTableData(
      id: serializer.fromJson<int>(json['id']),
      equipmentId: serializer.fromJson<int?>(json['equipmentId']),
      unitName: serializer.fromJson<String?>(json['unitName']),
      brand: serializer.fromJson<String?>(json['brand']),
      quantity: serializer.fromJson<int>(json['quantity']),
      roomId: serializer.fromJson<int?>(json['roomId']),
      rackSlot: serializer.fromJson<String?>(json['rackSlot']),
      loggedAt: serializer.fromJson<DateTime?>(json['loggedAt']),
      loggedBy: serializer.fromJson<String?>(json['loggedBy']),
      portCount: serializer.fromJson<int>(json['portCount']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'equipmentId': serializer.toJson<int?>(equipmentId),
      'unitName': serializer.toJson<String?>(unitName),
      'brand': serializer.toJson<String?>(brand),
      'quantity': serializer.toJson<int>(quantity),
      'roomId': serializer.toJson<int?>(roomId),
      'rackSlot': serializer.toJson<String?>(rackSlot),
      'loggedAt': serializer.toJson<DateTime?>(loggedAt),
      'loggedBy': serializer.toJson<String?>(loggedBy),
      'portCount': serializer.toJson<int>(portCount),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  InventoryLogTableData copyWith(
          {int? id,
          Value<int?> equipmentId = const Value.absent(),
          Value<String?> unitName = const Value.absent(),
          Value<String?> brand = const Value.absent(),
          int? quantity,
          Value<int?> roomId = const Value.absent(),
          Value<String?> rackSlot = const Value.absent(),
          Value<DateTime?> loggedAt = const Value.absent(),
          Value<String?> loggedBy = const Value.absent(),
          int? portCount,
          Value<String?> notes = const Value.absent()}) =>
      InventoryLogTableData(
        id: id ?? this.id,
        equipmentId: equipmentId.present ? equipmentId.value : this.equipmentId,
        unitName: unitName.present ? unitName.value : this.unitName,
        brand: brand.present ? brand.value : this.brand,
        quantity: quantity ?? this.quantity,
        roomId: roomId.present ? roomId.value : this.roomId,
        rackSlot: rackSlot.present ? rackSlot.value : this.rackSlot,
        loggedAt: loggedAt.present ? loggedAt.value : this.loggedAt,
        loggedBy: loggedBy.present ? loggedBy.value : this.loggedBy,
        portCount: portCount ?? this.portCount,
        notes: notes.present ? notes.value : this.notes,
      );
  InventoryLogTableData copyWithCompanion(InventoryLogTableCompanion data) {
    return InventoryLogTableData(
      id: data.id.present ? data.id.value : this.id,
      equipmentId:
          data.equipmentId.present ? data.equipmentId.value : this.equipmentId,
      unitName: data.unitName.present ? data.unitName.value : this.unitName,
      brand: data.brand.present ? data.brand.value : this.brand,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      roomId: data.roomId.present ? data.roomId.value : this.roomId,
      rackSlot: data.rackSlot.present ? data.rackSlot.value : this.rackSlot,
      loggedAt: data.loggedAt.present ? data.loggedAt.value : this.loggedAt,
      loggedBy: data.loggedBy.present ? data.loggedBy.value : this.loggedBy,
      portCount: data.portCount.present ? data.portCount.value : this.portCount,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('InventoryLogTableData(')
          ..write('id: $id, ')
          ..write('equipmentId: $equipmentId, ')
          ..write('unitName: $unitName, ')
          ..write('brand: $brand, ')
          ..write('quantity: $quantity, ')
          ..write('roomId: $roomId, ')
          ..write('rackSlot: $rackSlot, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('loggedBy: $loggedBy, ')
          ..write('portCount: $portCount, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, equipmentId, unitName, brand, quantity,
      roomId, rackSlot, loggedAt, loggedBy, portCount, notes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is InventoryLogTableData &&
          other.id == this.id &&
          other.equipmentId == this.equipmentId &&
          other.unitName == this.unitName &&
          other.brand == this.brand &&
          other.quantity == this.quantity &&
          other.roomId == this.roomId &&
          other.rackSlot == this.rackSlot &&
          other.loggedAt == this.loggedAt &&
          other.loggedBy == this.loggedBy &&
          other.portCount == this.portCount &&
          other.notes == this.notes);
}

class InventoryLogTableCompanion
    extends UpdateCompanion<InventoryLogTableData> {
  final Value<int> id;
  final Value<int?> equipmentId;
  final Value<String?> unitName;
  final Value<String?> brand;
  final Value<int> quantity;
  final Value<int?> roomId;
  final Value<String?> rackSlot;
  final Value<DateTime?> loggedAt;
  final Value<String?> loggedBy;
  final Value<int> portCount;
  final Value<String?> notes;
  const InventoryLogTableCompanion({
    this.id = const Value.absent(),
    this.equipmentId = const Value.absent(),
    this.unitName = const Value.absent(),
    this.brand = const Value.absent(),
    this.quantity = const Value.absent(),
    this.roomId = const Value.absent(),
    this.rackSlot = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.loggedBy = const Value.absent(),
    this.portCount = const Value.absent(),
    this.notes = const Value.absent(),
  });
  InventoryLogTableCompanion.insert({
    this.id = const Value.absent(),
    this.equipmentId = const Value.absent(),
    this.unitName = const Value.absent(),
    this.brand = const Value.absent(),
    required int quantity,
    this.roomId = const Value.absent(),
    this.rackSlot = const Value.absent(),
    this.loggedAt = const Value.absent(),
    this.loggedBy = const Value.absent(),
    required int portCount,
    this.notes = const Value.absent(),
  })  : quantity = Value(quantity),
        portCount = Value(portCount);
  static Insertable<InventoryLogTableData> custom({
    Expression<int>? id,
    Expression<int>? equipmentId,
    Expression<String>? unitName,
    Expression<String>? brand,
    Expression<int>? quantity,
    Expression<int>? roomId,
    Expression<String>? rackSlot,
    Expression<DateTime>? loggedAt,
    Expression<String>? loggedBy,
    Expression<int>? portCount,
    Expression<String>? notes,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (equipmentId != null) 'equipment_id': equipmentId,
      if (unitName != null) 'unit_name': unitName,
      if (brand != null) 'brand': brand,
      if (quantity != null) 'quantity': quantity,
      if (roomId != null) 'room_id': roomId,
      if (rackSlot != null) 'rack_slot': rackSlot,
      if (loggedAt != null) 'logged_at': loggedAt,
      if (loggedBy != null) 'logged_by': loggedBy,
      if (portCount != null) 'port_count': portCount,
      if (notes != null) 'notes': notes,
    });
  }

  InventoryLogTableCompanion copyWith(
      {Value<int>? id,
      Value<int?>? equipmentId,
      Value<String?>? unitName,
      Value<String?>? brand,
      Value<int>? quantity,
      Value<int?>? roomId,
      Value<String?>? rackSlot,
      Value<DateTime?>? loggedAt,
      Value<String?>? loggedBy,
      Value<int>? portCount,
      Value<String?>? notes}) {
    return InventoryLogTableCompanion(
      id: id ?? this.id,
      equipmentId: equipmentId ?? this.equipmentId,
      unitName: unitName ?? this.unitName,
      brand: brand ?? this.brand,
      quantity: quantity ?? this.quantity,
      roomId: roomId ?? this.roomId,
      rackSlot: rackSlot ?? this.rackSlot,
      loggedAt: loggedAt ?? this.loggedAt,
      loggedBy: loggedBy ?? this.loggedBy,
      portCount: portCount ?? this.portCount,
      notes: notes ?? this.notes,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (equipmentId.present) {
      map['equipment_id'] = Variable<int>(equipmentId.value);
    }
    if (unitName.present) {
      map['unit_name'] = Variable<String>(unitName.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (roomId.present) {
      map['room_id'] = Variable<int>(roomId.value);
    }
    if (rackSlot.present) {
      map['rack_slot'] = Variable<String>(rackSlot.value);
    }
    if (loggedAt.present) {
      map['logged_at'] = Variable<DateTime>(loggedAt.value);
    }
    if (loggedBy.present) {
      map['logged_by'] = Variable<String>(loggedBy.value);
    }
    if (portCount.present) {
      map['port_count'] = Variable<int>(portCount.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('InventoryLogTableCompanion(')
          ..write('id: $id, ')
          ..write('equipmentId: $equipmentId, ')
          ..write('unitName: $unitName, ')
          ..write('brand: $brand, ')
          ..write('quantity: $quantity, ')
          ..write('roomId: $roomId, ')
          ..write('rackSlot: $rackSlot, ')
          ..write('loggedAt: $loggedAt, ')
          ..write('loggedBy: $loggedBy, ')
          ..write('portCount: $portCount, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $EquipmentTableTable equipmentTable = $EquipmentTableTable(this);
  late final $ActivityLogTableTable activityLogTable =
      $ActivityLogTableTable(this);
  late final $RoomTableTable roomTable = $RoomTableTable(this);
  late final $InventoryLogTableTable inventoryLogTable =
      $InventoryLogTableTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [equipmentTable, activityLogTable, roomTable, inventoryLogTable];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules(
        [
          WritePropagation(
            on: TableUpdateQuery.onTableName('equipment_table',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('inventory_log_table', kind: UpdateKind.update),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('room_table',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('inventory_log_table', kind: UpdateKind.update),
            ],
          ),
        ],
      );
}

typedef $$EquipmentTableTableCreateCompanionBuilder = EquipmentTableCompanion
    Function({
  Value<int> id,
  required String unitName,
  required String brand,
  Value<String?> description,
  required String room,
  required String cabinet,
  Value<int> isActive,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
});
typedef $$EquipmentTableTableUpdateCompanionBuilder = EquipmentTableCompanion
    Function({
  Value<int> id,
  Value<String> unitName,
  Value<String> brand,
  Value<String?> description,
  Value<String> room,
  Value<String> cabinet,
  Value<int> isActive,
  Value<DateTime?> createdAt,
  Value<DateTime?> updatedAt,
});

final class $$EquipmentTableTableReferences extends BaseReferences<
    _$AppDatabase, $EquipmentTableTable, EquipmentTableData> {
  $$EquipmentTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$InventoryLogTableTable,
      List<InventoryLogTableData>> _inventoryLogTableRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.inventoryLogTable,
          aliasName: $_aliasNameGenerator(
              db.equipmentTable.id, db.inventoryLogTable.equipmentId));

  $$InventoryLogTableTableProcessedTableManager get inventoryLogTableRefs {
    final manager = $$InventoryLogTableTableTableManager(
            $_db, $_db.inventoryLogTable)
        .filter((f) => f.equipmentId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_inventoryLogTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$EquipmentTableTableFilterComposer
    extends Composer<_$AppDatabase, $EquipmentTableTable> {
  $$EquipmentTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unitName => $composableBuilder(
      column: $table.unitName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get brand => $composableBuilder(
      column: $table.brand, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get room => $composableBuilder(
      column: $table.room, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cabinet => $composableBuilder(
      column: $table.cabinet, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> inventoryLogTableRefs(
      Expression<bool> Function($$InventoryLogTableTableFilterComposer f) f) {
    final $$InventoryLogTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.inventoryLogTable,
        getReferencedColumn: (t) => t.equipmentId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$InventoryLogTableTableFilterComposer(
              $db: $db,
              $table: $db.inventoryLogTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$EquipmentTableTableOrderingComposer
    extends Composer<_$AppDatabase, $EquipmentTableTable> {
  $$EquipmentTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unitName => $composableBuilder(
      column: $table.unitName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get brand => $composableBuilder(
      column: $table.brand, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get room => $composableBuilder(
      column: $table.room, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cabinet => $composableBuilder(
      column: $table.cabinet, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$EquipmentTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $EquipmentTableTable> {
  $$EquipmentTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get unitName =>
      $composableBuilder(column: $table.unitName, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<String> get room =>
      $composableBuilder(column: $table.room, builder: (column) => column);

  GeneratedColumn<String> get cabinet =>
      $composableBuilder(column: $table.cabinet, builder: (column) => column);

  GeneratedColumn<int> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> inventoryLogTableRefs<T extends Object>(
      Expression<T> Function($$InventoryLogTableTableAnnotationComposer a) f) {
    final $$InventoryLogTableTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.inventoryLogTable,
            getReferencedColumn: (t) => t.equipmentId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$InventoryLogTableTableAnnotationComposer(
                  $db: $db,
                  $table: $db.inventoryLogTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }
}

class $$EquipmentTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $EquipmentTableTable,
    EquipmentTableData,
    $$EquipmentTableTableFilterComposer,
    $$EquipmentTableTableOrderingComposer,
    $$EquipmentTableTableAnnotationComposer,
    $$EquipmentTableTableCreateCompanionBuilder,
    $$EquipmentTableTableUpdateCompanionBuilder,
    (EquipmentTableData, $$EquipmentTableTableReferences),
    EquipmentTableData,
    PrefetchHooks Function({bool inventoryLogTableRefs})> {
  $$EquipmentTableTableTableManager(
      _$AppDatabase db, $EquipmentTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EquipmentTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EquipmentTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EquipmentTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> unitName = const Value.absent(),
            Value<String> brand = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<String> room = const Value.absent(),
            Value<String> cabinet = const Value.absent(),
            Value<int> isActive = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
          }) =>
              EquipmentTableCompanion(
            id: id,
            unitName: unitName,
            brand: brand,
            description: description,
            room: room,
            cabinet: cabinet,
            isActive: isActive,
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String unitName,
            required String brand,
            Value<String?> description = const Value.absent(),
            required String room,
            required String cabinet,
            Value<int> isActive = const Value.absent(),
            Value<DateTime?> createdAt = const Value.absent(),
            Value<DateTime?> updatedAt = const Value.absent(),
          }) =>
              EquipmentTableCompanion.insert(
            id: id,
            unitName: unitName,
            brand: brand,
            description: description,
            room: room,
            cabinet: cabinet,
            isActive: isActive,
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$EquipmentTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({inventoryLogTableRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (inventoryLogTableRefs) db.inventoryLogTable
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (inventoryLogTableRefs)
                    await $_getPrefetchedData<EquipmentTableData,
                            $EquipmentTableTable, InventoryLogTableData>(
                        currentTable: table,
                        referencedTable: $$EquipmentTableTableReferences
                            ._inventoryLogTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$EquipmentTableTableReferences(db, table, p0)
                                .inventoryLogTableRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.equipmentId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$EquipmentTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $EquipmentTableTable,
    EquipmentTableData,
    $$EquipmentTableTableFilterComposer,
    $$EquipmentTableTableOrderingComposer,
    $$EquipmentTableTableAnnotationComposer,
    $$EquipmentTableTableCreateCompanionBuilder,
    $$EquipmentTableTableUpdateCompanionBuilder,
    (EquipmentTableData, $$EquipmentTableTableReferences),
    EquipmentTableData,
    PrefetchHooks Function({bool inventoryLogTableRefs})>;
typedef $$ActivityLogTableTableCreateCompanionBuilder
    = ActivityLogTableCompanion Function({
  Value<int> id,
  Value<int?> equipmentId,
  Value<String?> unitName,
  Value<String?> brand,
  required String actionType,
  Value<String?> room,
  Value<String?> cabinet,
  Value<DateTime?> performedAt,
  Value<String?> performedBy,
  Value<String?> details,
});
typedef $$ActivityLogTableTableUpdateCompanionBuilder
    = ActivityLogTableCompanion Function({
  Value<int> id,
  Value<int?> equipmentId,
  Value<String?> unitName,
  Value<String?> brand,
  Value<String> actionType,
  Value<String?> room,
  Value<String?> cabinet,
  Value<DateTime?> performedAt,
  Value<String?> performedBy,
  Value<String?> details,
});

class $$ActivityLogTableTableFilterComposer
    extends Composer<_$AppDatabase, $ActivityLogTableTable> {
  $$ActivityLogTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get equipmentId => $composableBuilder(
      column: $table.equipmentId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unitName => $composableBuilder(
      column: $table.unitName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get brand => $composableBuilder(
      column: $table.brand, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get actionType => $composableBuilder(
      column: $table.actionType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get room => $composableBuilder(
      column: $table.room, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cabinet => $composableBuilder(
      column: $table.cabinet, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get performedAt => $composableBuilder(
      column: $table.performedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get performedBy => $composableBuilder(
      column: $table.performedBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get details => $composableBuilder(
      column: $table.details, builder: (column) => ColumnFilters(column));
}

class $$ActivityLogTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ActivityLogTableTable> {
  $$ActivityLogTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get equipmentId => $composableBuilder(
      column: $table.equipmentId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unitName => $composableBuilder(
      column: $table.unitName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get brand => $composableBuilder(
      column: $table.brand, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get actionType => $composableBuilder(
      column: $table.actionType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get room => $composableBuilder(
      column: $table.room, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cabinet => $composableBuilder(
      column: $table.cabinet, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get performedAt => $composableBuilder(
      column: $table.performedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get performedBy => $composableBuilder(
      column: $table.performedBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get details => $composableBuilder(
      column: $table.details, builder: (column) => ColumnOrderings(column));
}

class $$ActivityLogTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActivityLogTableTable> {
  $$ActivityLogTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get equipmentId => $composableBuilder(
      column: $table.equipmentId, builder: (column) => column);

  GeneratedColumn<String> get unitName =>
      $composableBuilder(column: $table.unitName, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get actionType => $composableBuilder(
      column: $table.actionType, builder: (column) => column);

  GeneratedColumn<String> get room =>
      $composableBuilder(column: $table.room, builder: (column) => column);

  GeneratedColumn<String> get cabinet =>
      $composableBuilder(column: $table.cabinet, builder: (column) => column);

  GeneratedColumn<DateTime> get performedAt => $composableBuilder(
      column: $table.performedAt, builder: (column) => column);

  GeneratedColumn<String> get performedBy => $composableBuilder(
      column: $table.performedBy, builder: (column) => column);

  GeneratedColumn<String> get details =>
      $composableBuilder(column: $table.details, builder: (column) => column);
}

class $$ActivityLogTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ActivityLogTableTable,
    ActivityLogTableData,
    $$ActivityLogTableTableFilterComposer,
    $$ActivityLogTableTableOrderingComposer,
    $$ActivityLogTableTableAnnotationComposer,
    $$ActivityLogTableTableCreateCompanionBuilder,
    $$ActivityLogTableTableUpdateCompanionBuilder,
    (
      ActivityLogTableData,
      BaseReferences<_$AppDatabase, $ActivityLogTableTable,
          ActivityLogTableData>
    ),
    ActivityLogTableData,
    PrefetchHooks Function()> {
  $$ActivityLogTableTableTableManager(
      _$AppDatabase db, $ActivityLogTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActivityLogTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActivityLogTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActivityLogTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int?> equipmentId = const Value.absent(),
            Value<String?> unitName = const Value.absent(),
            Value<String?> brand = const Value.absent(),
            Value<String> actionType = const Value.absent(),
            Value<String?> room = const Value.absent(),
            Value<String?> cabinet = const Value.absent(),
            Value<DateTime?> performedAt = const Value.absent(),
            Value<String?> performedBy = const Value.absent(),
            Value<String?> details = const Value.absent(),
          }) =>
              ActivityLogTableCompanion(
            id: id,
            equipmentId: equipmentId,
            unitName: unitName,
            brand: brand,
            actionType: actionType,
            room: room,
            cabinet: cabinet,
            performedAt: performedAt,
            performedBy: performedBy,
            details: details,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int?> equipmentId = const Value.absent(),
            Value<String?> unitName = const Value.absent(),
            Value<String?> brand = const Value.absent(),
            required String actionType,
            Value<String?> room = const Value.absent(),
            Value<String?> cabinet = const Value.absent(),
            Value<DateTime?> performedAt = const Value.absent(),
            Value<String?> performedBy = const Value.absent(),
            Value<String?> details = const Value.absent(),
          }) =>
              ActivityLogTableCompanion.insert(
            id: id,
            equipmentId: equipmentId,
            unitName: unitName,
            brand: brand,
            actionType: actionType,
            room: room,
            cabinet: cabinet,
            performedAt: performedAt,
            performedBy: performedBy,
            details: details,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ActivityLogTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ActivityLogTableTable,
    ActivityLogTableData,
    $$ActivityLogTableTableFilterComposer,
    $$ActivityLogTableTableOrderingComposer,
    $$ActivityLogTableTableAnnotationComposer,
    $$ActivityLogTableTableCreateCompanionBuilder,
    $$ActivityLogTableTableUpdateCompanionBuilder,
    (
      ActivityLogTableData,
      BaseReferences<_$AppDatabase, $ActivityLogTableTable,
          ActivityLogTableData>
    ),
    ActivityLogTableData,
    PrefetchHooks Function()>;
typedef $$RoomTableTableCreateCompanionBuilder = RoomTableCompanion Function({
  Value<int> id,
  required String name,
  Value<String> floor,
  Value<String?> description,
  Value<int> slotCount,
  Value<int> occupiedSlots,
  Value<int> isActive,
});
typedef $$RoomTableTableUpdateCompanionBuilder = RoomTableCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> floor,
  Value<String?> description,
  Value<int> slotCount,
  Value<int> occupiedSlots,
  Value<int> isActive,
});

final class $$RoomTableTableReferences
    extends BaseReferences<_$AppDatabase, $RoomTableTable, RoomTableData> {
  $$RoomTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$InventoryLogTableTable,
      List<InventoryLogTableData>> _inventoryLogTableRefsTable(
          _$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.inventoryLogTable,
          aliasName: $_aliasNameGenerator(
              db.roomTable.id, db.inventoryLogTable.roomId));

  $$InventoryLogTableTableProcessedTableManager get inventoryLogTableRefs {
    final manager =
        $$InventoryLogTableTableTableManager($_db, $_db.inventoryLogTable)
            .filter((f) => f.roomId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache =
        $_typedResult.readTableOrNull(_inventoryLogTableRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$RoomTableTableFilterComposer
    extends Composer<_$AppDatabase, $RoomTableTable> {
  $$RoomTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get floor => $composableBuilder(
      column: $table.floor, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get slotCount => $composableBuilder(
      column: $table.slotCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get occupiedSlots => $composableBuilder(
      column: $table.occupiedSlots, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  Expression<bool> inventoryLogTableRefs(
      Expression<bool> Function($$InventoryLogTableTableFilterComposer f) f) {
    final $$InventoryLogTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.inventoryLogTable,
        getReferencedColumn: (t) => t.roomId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$InventoryLogTableTableFilterComposer(
              $db: $db,
              $table: $db.inventoryLogTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$RoomTableTableOrderingComposer
    extends Composer<_$AppDatabase, $RoomTableTable> {
  $$RoomTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get floor => $composableBuilder(
      column: $table.floor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get slotCount => $composableBuilder(
      column: $table.slotCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get occupiedSlots => $composableBuilder(
      column: $table.occupiedSlots,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));
}

class $$RoomTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $RoomTableTable> {
  $$RoomTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get floor =>
      $composableBuilder(column: $table.floor, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
      column: $table.description, builder: (column) => column);

  GeneratedColumn<int> get slotCount =>
      $composableBuilder(column: $table.slotCount, builder: (column) => column);

  GeneratedColumn<int> get occupiedSlots => $composableBuilder(
      column: $table.occupiedSlots, builder: (column) => column);

  GeneratedColumn<int> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  Expression<T> inventoryLogTableRefs<T extends Object>(
      Expression<T> Function($$InventoryLogTableTableAnnotationComposer a) f) {
    final $$InventoryLogTableTableAnnotationComposer composer =
        $composerBuilder(
            composer: this,
            getCurrentColumn: (t) => t.id,
            referencedTable: $db.inventoryLogTable,
            getReferencedColumn: (t) => t.roomId,
            builder: (joinBuilder,
                    {$addJoinBuilderToRootComposer,
                    $removeJoinBuilderFromRootComposer}) =>
                $$InventoryLogTableTableAnnotationComposer(
                  $db: $db,
                  $table: $db.inventoryLogTable,
                  $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                  joinBuilder: joinBuilder,
                  $removeJoinBuilderFromRootComposer:
                      $removeJoinBuilderFromRootComposer,
                ));
    return f(composer);
  }
}

class $$RoomTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $RoomTableTable,
    RoomTableData,
    $$RoomTableTableFilterComposer,
    $$RoomTableTableOrderingComposer,
    $$RoomTableTableAnnotationComposer,
    $$RoomTableTableCreateCompanionBuilder,
    $$RoomTableTableUpdateCompanionBuilder,
    (RoomTableData, $$RoomTableTableReferences),
    RoomTableData,
    PrefetchHooks Function({bool inventoryLogTableRefs})> {
  $$RoomTableTableTableManager(_$AppDatabase db, $RoomTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RoomTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RoomTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RoomTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> floor = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<int> slotCount = const Value.absent(),
            Value<int> occupiedSlots = const Value.absent(),
            Value<int> isActive = const Value.absent(),
          }) =>
              RoomTableCompanion(
            id: id,
            name: name,
            floor: floor,
            description: description,
            slotCount: slotCount,
            occupiedSlots: occupiedSlots,
            isActive: isActive,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<String> floor = const Value.absent(),
            Value<String?> description = const Value.absent(),
            Value<int> slotCount = const Value.absent(),
            Value<int> occupiedSlots = const Value.absent(),
            Value<int> isActive = const Value.absent(),
          }) =>
              RoomTableCompanion.insert(
            id: id,
            name: name,
            floor: floor,
            description: description,
            slotCount: slotCount,
            occupiedSlots: occupiedSlots,
            isActive: isActive,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$RoomTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({inventoryLogTableRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (inventoryLogTableRefs) db.inventoryLogTable
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (inventoryLogTableRefs)
                    await $_getPrefetchedData<RoomTableData, $RoomTableTable,
                            InventoryLogTableData>(
                        currentTable: table,
                        referencedTable: $$RoomTableTableReferences
                            ._inventoryLogTableRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$RoomTableTableReferences(db, table, p0)
                                .inventoryLogTableRefs,
                        referencedItemsForCurrentItem: (item,
                                referencedItems) =>
                            referencedItems.where((e) => e.roomId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$RoomTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $RoomTableTable,
    RoomTableData,
    $$RoomTableTableFilterComposer,
    $$RoomTableTableOrderingComposer,
    $$RoomTableTableAnnotationComposer,
    $$RoomTableTableCreateCompanionBuilder,
    $$RoomTableTableUpdateCompanionBuilder,
    (RoomTableData, $$RoomTableTableReferences),
    RoomTableData,
    PrefetchHooks Function({bool inventoryLogTableRefs})>;
typedef $$InventoryLogTableTableCreateCompanionBuilder
    = InventoryLogTableCompanion Function({
  Value<int> id,
  Value<int?> equipmentId,
  Value<String?> unitName,
  Value<String?> brand,
  required int quantity,
  Value<int?> roomId,
  Value<String?> rackSlot,
  Value<DateTime?> loggedAt,
  Value<String?> loggedBy,
  required int portCount,
  Value<String?> notes,
});
typedef $$InventoryLogTableTableUpdateCompanionBuilder
    = InventoryLogTableCompanion Function({
  Value<int> id,
  Value<int?> equipmentId,
  Value<String?> unitName,
  Value<String?> brand,
  Value<int> quantity,
  Value<int?> roomId,
  Value<String?> rackSlot,
  Value<DateTime?> loggedAt,
  Value<String?> loggedBy,
  Value<int> portCount,
  Value<String?> notes,
});

final class $$InventoryLogTableTableReferences extends BaseReferences<
    _$AppDatabase, $InventoryLogTableTable, InventoryLogTableData> {
  $$InventoryLogTableTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $EquipmentTableTable _equipmentIdTable(_$AppDatabase db) =>
      db.equipmentTable.createAlias($_aliasNameGenerator(
          db.inventoryLogTable.equipmentId, db.equipmentTable.id));

  $$EquipmentTableTableProcessedTableManager? get equipmentId {
    final $_column = $_itemColumn<int>('equipment_id');
    if ($_column == null) return null;
    final manager = $$EquipmentTableTableTableManager($_db, $_db.equipmentTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_equipmentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $RoomTableTable _roomIdTable(_$AppDatabase db) =>
      db.roomTable.createAlias(
          $_aliasNameGenerator(db.inventoryLogTable.roomId, db.roomTable.id));

  $$RoomTableTableProcessedTableManager? get roomId {
    final $_column = $_itemColumn<int>('room_id');
    if ($_column == null) return null;
    final manager = $$RoomTableTableTableManager($_db, $_db.roomTable)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_roomIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$InventoryLogTableTableFilterComposer
    extends Composer<_$AppDatabase, $InventoryLogTableTable> {
  $$InventoryLogTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unitName => $composableBuilder(
      column: $table.unitName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get brand => $composableBuilder(
      column: $table.brand, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get quantity => $composableBuilder(
      column: $table.quantity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rackSlot => $composableBuilder(
      column: $table.rackSlot, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get loggedAt => $composableBuilder(
      column: $table.loggedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get loggedBy => $composableBuilder(
      column: $table.loggedBy, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get portCount => $composableBuilder(
      column: $table.portCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  $$EquipmentTableTableFilterComposer get equipmentId {
    final $$EquipmentTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.equipmentId,
        referencedTable: $db.equipmentTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$EquipmentTableTableFilterComposer(
              $db: $db,
              $table: $db.equipmentTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$RoomTableTableFilterComposer get roomId {
    final $$RoomTableTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.roomId,
        referencedTable: $db.roomTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RoomTableTableFilterComposer(
              $db: $db,
              $table: $db.roomTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$InventoryLogTableTableOrderingComposer
    extends Composer<_$AppDatabase, $InventoryLogTableTable> {
  $$InventoryLogTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unitName => $composableBuilder(
      column: $table.unitName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get brand => $composableBuilder(
      column: $table.brand, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get quantity => $composableBuilder(
      column: $table.quantity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rackSlot => $composableBuilder(
      column: $table.rackSlot, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get loggedAt => $composableBuilder(
      column: $table.loggedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get loggedBy => $composableBuilder(
      column: $table.loggedBy, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get portCount => $composableBuilder(
      column: $table.portCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  $$EquipmentTableTableOrderingComposer get equipmentId {
    final $$EquipmentTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.equipmentId,
        referencedTable: $db.equipmentTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$EquipmentTableTableOrderingComposer(
              $db: $db,
              $table: $db.equipmentTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$RoomTableTableOrderingComposer get roomId {
    final $$RoomTableTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.roomId,
        referencedTable: $db.roomTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RoomTableTableOrderingComposer(
              $db: $db,
              $table: $db.roomTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$InventoryLogTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $InventoryLogTableTable> {
  $$InventoryLogTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get unitName =>
      $composableBuilder(column: $table.unitName, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get rackSlot =>
      $composableBuilder(column: $table.rackSlot, builder: (column) => column);

  GeneratedColumn<DateTime> get loggedAt =>
      $composableBuilder(column: $table.loggedAt, builder: (column) => column);

  GeneratedColumn<String> get loggedBy =>
      $composableBuilder(column: $table.loggedBy, builder: (column) => column);

  GeneratedColumn<int> get portCount =>
      $composableBuilder(column: $table.portCount, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  $$EquipmentTableTableAnnotationComposer get equipmentId {
    final $$EquipmentTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.equipmentId,
        referencedTable: $db.equipmentTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$EquipmentTableTableAnnotationComposer(
              $db: $db,
              $table: $db.equipmentTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$RoomTableTableAnnotationComposer get roomId {
    final $$RoomTableTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.roomId,
        referencedTable: $db.roomTable,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RoomTableTableAnnotationComposer(
              $db: $db,
              $table: $db.roomTable,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$InventoryLogTableTableTableManager extends RootTableManager<
    _$AppDatabase,
    $InventoryLogTableTable,
    InventoryLogTableData,
    $$InventoryLogTableTableFilterComposer,
    $$InventoryLogTableTableOrderingComposer,
    $$InventoryLogTableTableAnnotationComposer,
    $$InventoryLogTableTableCreateCompanionBuilder,
    $$InventoryLogTableTableUpdateCompanionBuilder,
    (InventoryLogTableData, $$InventoryLogTableTableReferences),
    InventoryLogTableData,
    PrefetchHooks Function({bool equipmentId, bool roomId})> {
  $$InventoryLogTableTableTableManager(
      _$AppDatabase db, $InventoryLogTableTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$InventoryLogTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$InventoryLogTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$InventoryLogTableTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int?> equipmentId = const Value.absent(),
            Value<String?> unitName = const Value.absent(),
            Value<String?> brand = const Value.absent(),
            Value<int> quantity = const Value.absent(),
            Value<int?> roomId = const Value.absent(),
            Value<String?> rackSlot = const Value.absent(),
            Value<DateTime?> loggedAt = const Value.absent(),
            Value<String?> loggedBy = const Value.absent(),
            Value<int> portCount = const Value.absent(),
            Value<String?> notes = const Value.absent(),
          }) =>
              InventoryLogTableCompanion(
            id: id,
            equipmentId: equipmentId,
            unitName: unitName,
            brand: brand,
            quantity: quantity,
            roomId: roomId,
            rackSlot: rackSlot,
            loggedAt: loggedAt,
            loggedBy: loggedBy,
            portCount: portCount,
            notes: notes,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int?> equipmentId = const Value.absent(),
            Value<String?> unitName = const Value.absent(),
            Value<String?> brand = const Value.absent(),
            required int quantity,
            Value<int?> roomId = const Value.absent(),
            Value<String?> rackSlot = const Value.absent(),
            Value<DateTime?> loggedAt = const Value.absent(),
            Value<String?> loggedBy = const Value.absent(),
            required int portCount,
            Value<String?> notes = const Value.absent(),
          }) =>
              InventoryLogTableCompanion.insert(
            id: id,
            equipmentId: equipmentId,
            unitName: unitName,
            brand: brand,
            quantity: quantity,
            roomId: roomId,
            rackSlot: rackSlot,
            loggedAt: loggedAt,
            loggedBy: loggedBy,
            portCount: portCount,
            notes: notes,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$InventoryLogTableTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({equipmentId = false, roomId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (equipmentId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.equipmentId,
                    referencedTable: $$InventoryLogTableTableReferences
                        ._equipmentIdTable(db),
                    referencedColumn: $$InventoryLogTableTableReferences
                        ._equipmentIdTable(db)
                        .id,
                  ) as T;
                }
                if (roomId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.roomId,
                    referencedTable:
                        $$InventoryLogTableTableReferences._roomIdTable(db),
                    referencedColumn:
                        $$InventoryLogTableTableReferences._roomIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$InventoryLogTableTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $InventoryLogTableTable,
    InventoryLogTableData,
    $$InventoryLogTableTableFilterComposer,
    $$InventoryLogTableTableOrderingComposer,
    $$InventoryLogTableTableAnnotationComposer,
    $$InventoryLogTableTableCreateCompanionBuilder,
    $$InventoryLogTableTableUpdateCompanionBuilder,
    (InventoryLogTableData, $$InventoryLogTableTableReferences),
    InventoryLogTableData,
    PrefetchHooks Function({bool equipmentId, bool roomId})>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$EquipmentTableTableTableManager get equipmentTable =>
      $$EquipmentTableTableTableManager(_db, _db.equipmentTable);
  $$ActivityLogTableTableTableManager get activityLogTable =>
      $$ActivityLogTableTableTableManager(_db, _db.activityLogTable);
  $$RoomTableTableTableManager get roomTable =>
      $$RoomTableTableTableManager(_db, _db.roomTable);
  $$InventoryLogTableTableTableManager get inventoryLogTable =>
      $$InventoryLogTableTableTableManager(_db, _db.inventoryLogTable);
}
