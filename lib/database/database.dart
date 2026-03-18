import 'package:drift/drift.dart';
import 'connection.dart';

part 'database.g.dart';

// ─── Tables ──────────────────────────────────────────────────

class EquipmentTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get unitName => text()();
  TextColumn get brand => text()();
  TextColumn get description => text().nullable()();
  TextColumn get room => text()();
  TextColumn get cabinet => text()();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
}

class ActivityLogTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get equipmentId => integer().nullable()();
  TextColumn get unitName => text().nullable()();
  TextColumn get brand => text().nullable()();
  TextColumn get actionType => text()();
  TextColumn get room => text().nullable()();
  TextColumn get cabinet => text().nullable()();
  DateTimeColumn get performedAt => dateTime().nullable()();
  TextColumn get performedBy => text().nullable()();
  TextColumn get details => text().nullable()();
}

/// A data class to hold the result of a join between ActivityLog and Equipment.
class ActivityLogWithEquipment {
  final ActivityLogTableData log;
  final EquipmentTableData? equipment;

  ActivityLogWithEquipment({required this.log, this.equipment});
}

/// A data class to hold the result of a join between InventoryLog, Equipment, and Room.
class InventoryLogWithDetails {
  final InventoryLogTableData log;
  final EquipmentTableData? equipment;
  final RoomTableData? room;

  InventoryLogWithDetails({required this.log, this.equipment, this.room});
}

class InventoryLogTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get equipmentId => integer().nullable().references(EquipmentTable, #id, onDelete: KeyAction.setNull)();
  TextColumn get unitName => text().nullable()();
  TextColumn get brand => text().nullable()();
  IntColumn get quantity => integer()();
  IntColumn get roomId => integer().nullable().references(RoomTable, #id, onDelete: KeyAction.setNull)();
  TextColumn get rackSlot => text().nullable()();
  DateTimeColumn get loggedAt => dateTime().nullable()();
  TextColumn get loggedBy => text().nullable()();
  IntColumn get portCount => integer()();
  TextColumn get notes => text().nullable()();
}

class RoomTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get floor => text().withDefault(const Constant(''))();
  TextColumn get description => text().nullable()();
  IntColumn get slotCount => integer().withDefault(const Constant(0))();
  IntColumn get occupiedSlots => integer().withDefault(const Constant(0))();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
}

// ─── Database ────────────────────────────────────────────────

@DriftDatabase(tables: [
  EquipmentTable,
  ActivityLogTable,
  InventoryLogTable,
  RoomTable,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 9;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // Robust migration: Ensure tables exist if upgrading from a very old version
        // where these tables might not have been created yet.
        // We use try-catch to ignore errors if the tables already exist.
        try { await m.createTable(roomTable); } catch (_) {}
        try { await m.createTable(activityLogTable); } catch (_) {}
        try { await m.createTable(inventoryLogTable); } catch (_) {}

        if (from < 7) {
          // Attempt to add the column. Wrapped in try-catch because if the table 
          // was just created above, it already has this column, and addColumn would fail.
          try {
            await m.addColumn(inventoryLogTable, inventoryLogTable.unitName);
          } catch (_) {}
        }
        if (from < 8) {
          try { await m.addColumn(inventoryLogTable, inventoryLogTable.brand); } catch (_) {}
          try { await m.addColumn(activityLogTable, activityLogTable.unitName); } catch (_) {}
          try { await m.addColumn(activityLogTable, activityLogTable.brand); } catch (_) {}
        }
        if (from < 9) {
          try { await m.addColumn(roomTable, roomTable.isActive); } catch (_) {}
        }
      },
      beforeOpen: (details) async {
        // Enable foreign keys (crucial for .references to work)
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }

  // ─── Equipment Operations ───────────────────────────────────

  Future<int> insertEquipment({
    required String unitName,
    required String brand,
    String? description,
    required String room,
    required String cabinet,
    bool isActive = true,
  }) async {
    return into(equipmentTable).insert(
      EquipmentTableCompanion(
        unitName: Value(unitName.trim()),
        brand: Value(brand.trim()),
        description: Value(description),
        room: Value(room.trim()),
        cabinet: Value(cabinet.trim()),
        isActive: Value(isActive ? 1 : 0),
        createdAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<EquipmentTableData>> getAllEquipment({
    String? search,
    bool? active,
  }) async {
    var query = select(equipmentTable);

    if (search != null && search.isNotEmpty) {
      final searchLower = search.toLowerCase();
      query = query
        ..where((eq) =>
            eq.unitName.lower().like('%$searchLower%') |
            eq.brand.lower().like('%$searchLower%') |
            eq.description.lower().like('%$searchLower%'));
    }

    if (active != null) {
      query = query..where((eq) => eq.isActive.equals(active ? 1 : 0));
    }

    return query.get();
  }

  Future<EquipmentTableData?> getEquipmentById(int id) async {
    return (select(equipmentTable)..where((eq) => eq.id.equals(id)))
        .getSingleOrNull();
  }

  Future<EquipmentTableData?> getEquipmentByDetails({
    required String unitName,
    required String brand,
    required String room,
    required String cabinet,
  }) {
    return (select(equipmentTable)
          ..where((eq) =>
              eq.unitName.equals(unitName) &
              eq.brand.equals(brand) &
              eq.room.equals(room) &
              eq.cabinet.equals(cabinet)))
        .getSingleOrNull();
  }

  Future<EquipmentTableData?> getEquipmentByUnitName(String unitName) {
    return (select(equipmentTable)
          ..where((eq) => eq.unitName.lower().equals(unitName.toLowerCase())))
        .getSingleOrNull();
  }

  Future<int> updateEquipment(
    int id, {
    required String unitName,
    required String brand,
    String? description,
    required String room,
    required String cabinet,
  }) async {
    return (update(equipmentTable)..where((eq) => eq.id.equals(id)))
        .write(
      EquipmentTableCompanion(
        unitName: Value(unitName.trim()),
        brand: Value(brand.trim()),
        description: Value(description),
        room: Value(room.trim()),
        cabinet: Value(cabinet.trim()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> setEquipmentActiveStatus(int id, bool isActive) async {
    return (update(equipmentTable)..where((eq) => eq.id.equals(id)))
        .write(EquipmentTableCompanion(
          isActive: Value(isActive ? 1 : 0),
          updatedAt: Value(DateTime.now()),
        ));
  }

  Future<int> deleteEquipmentByDetails({
    required String unitName,
    required String brand,
    required String room,
    required String cabinet,
  }) async {
    return (delete(equipmentTable)
          ..where((eq) =>
              eq.unitName.equals(unitName) &
              eq.brand.equals(brand) &
              eq.room.equals(room) &
              eq.cabinet.equals(cabinet)))
        .go();
  }

  Future<int> deleteEquipmentById(int id) async {
    return (delete(equipmentTable)..where((eq) => eq.id.equals(id))).go();
  }

  // ─── Activity Log Operations ────────────────────────────────

  Future<int> insertActivityLog({
    int? equipmentId,
    String? unitName,
    String? brand,
    required String actionType,
    String? performedBy,
    String? details,
    String? room,
    String? cabinet,
  }) async {
    return into(activityLogTable).insert(
      ActivityLogTableCompanion(
        equipmentId: Value(equipmentId),
        unitName: Value(unitName),
        brand: Value(brand),
        actionType: Value(actionType),
        room: Value(room),
        cabinet: Value(cabinet),
        performedAt: Value(DateTime.now()),
        performedBy: Value(performedBy ?? 'mobile'),
        details: Value(details),
      ),
    );
  }

  Future<List<ActivityLogTableData>> getActivityLog({int? limit}) async {
    var query = select(activityLogTable)
      ..orderBy([(t) => OrderingTerm(expression: t.performedAt, mode: OrderingMode.desc)]);

    if (limit != null) {
      query = query..limit(limit);
    }

    return query.get();
  }

  /// Helper to apply a date range filter to a query.
  void _applyDateFilter(
    JoinedSelectStatement query,
    Expression<DateTime> dateColumn,
    String? dateFrom,
    String? dateTo,
  ) {
    if (dateFrom != null) {
      try {
        query.where(dateColumn.isBiggerOrEqual(Variable(DateTime.parse(dateFrom))));
      } catch (_) { /* Ignore invalid date format */ }
    }
    if (dateTo != null) {
      try {
        final toDate = DateTime.parse(dateTo);
        final nextDay = DateTime(toDate.year, toDate.month, toDate.day + 1);
        query.where(dateColumn.isSmallerThan(Variable(nextDay)));
      } catch (_) { /* Ignore invalid date format */ }
    }
  }

  Future<List<ActivityLogWithEquipment>> getFilteredActivityLogs({
    String? dateFrom,
    String? dateTo,
    String? search,
    String? roomName,
    String? actionType,
  }) async {
    final query = select(activityLogTable).join([
      leftOuterJoin(
          equipmentTable, equipmentTable.id.equalsExp(activityLogTable.equipmentId))
    ]);
    _applyDateFilter(query, activityLogTable.performedAt as Expression<DateTime>, dateFrom, dateTo);
    if (roomName != null && roomName.isNotEmpty) {
      // Filter by the room recorded in the log OR the equipment's current room
      query.where(activityLogTable.room.equals(roomName) | equipmentTable.room.equals(roomName));
    }

    if (search != null && search.isNotEmpty) {
      final searchLower = search.toLowerCase();
      query.where(
          activityLogTable.unitName.lower().like('%$searchLower%') |
          activityLogTable.brand.lower().like('%$searchLower%') |
          equipmentTable.unitName.lower().like('%$searchLower%') |
          equipmentTable.brand.lower().like('%$searchLower%'));
    }

    if (actionType != null && actionType.isNotEmpty) {
      query.where(activityLogTable.actionType.equals(actionType));
    }

    query.orderBy([OrderingTerm.desc(activityLogTable.performedAt)]);

    return query.map((row) {
      return ActivityLogWithEquipment(
        log: row.readTable(activityLogTable),
        equipment: row.readTableOrNull(equipmentTable),
      );
    }).get();
  }

  // ─── Inventory Log Operations ───────────────────────────────

  Future<int> insertInventoryLog({
    int? equipmentId,
    String? unitName,
    String? brand,
    required int quantity,
    required int portCount,
    int? roomId,
    String? rackSlot,
    String? notes,
    String? loggedBy,
  }) async {
    return into(inventoryLogTable).insert(
      InventoryLogTableCompanion(
        equipmentId: Value(equipmentId),
        unitName: Value(unitName),
        brand: Value(brand),
        quantity: Value(quantity),
        portCount: Value(portCount),
        roomId: Value(roomId),
        rackSlot: Value(rackSlot),
        loggedAt: Value(DateTime.now()),
        loggedBy: Value(loggedBy ?? 'mobile'),
        notes: Value(notes),
      ),
    );
  }

  Future<List<InventoryLogWithDetails>> getInventoryLog({
    String? dateFrom,
    String? dateTo,
    int? equipmentId,
    String? search,
    String? roomName,
  }) async {
    final query = select(inventoryLogTable).join([
      leftOuterJoin(
          equipmentTable, equipmentTable.id.equalsExp(inventoryLogTable.equipmentId)),
      leftOuterJoin(roomTable, roomTable.id.equalsExp(inventoryLogTable.roomId))
    ]);
    _applyDateFilter(query, inventoryLogTable.loggedAt as Expression<DateTime>, dateFrom, dateTo);
    if (equipmentId != null) {
      query.where(inventoryLogTable.equipmentId.equals(equipmentId));
    }

    if (roomName != null && roomName.isNotEmpty) {
      query.where(roomTable.name.equals(roomName) | equipmentTable.room.equals(roomName));
    }

    if (search != null && search.isNotEmpty) {
      final searchLower = search.toLowerCase();
      query.where(
          inventoryLogTable.unitName.lower().like('%$searchLower%') |
          inventoryLogTable.brand.lower().like('%$searchLower%') |
          equipmentTable.unitName.lower().like('%$searchLower%') |
          equipmentTable.brand.lower().like('%$searchLower%'));
    }

    query.orderBy([OrderingTerm.desc(inventoryLogTable.loggedAt)]);

    return query.map((row) {
      return InventoryLogWithDetails(
        log: row.readTable(inventoryLogTable),
        equipment: row.readTableOrNull(equipmentTable),
        room: row.readTableOrNull(roomTable),
      );
    }).get();
  }

  // ─── Room Operations ───────────────────────────────────────

  Future<int> insertRoom({required String name, String? description}) async {
    return into(roomTable).insert(
      RoomTableCompanion(
        name: Value(name),
        description: Value(description),
      ),
    );
  }

  Future<List<RoomTableData>> getAllRooms({bool? active = true}) async {
    var query = select(roomTable);
    if (active != null) {
      query.where((r) => r.isActive.equals(active ? 1 : 0));
    }
    return query.get();
  }

  Future<int> setRoomActiveStatus(int id, bool isActive) async {
    return (update(roomTable)..where((r) => r.id.equals(id)))
        .write(RoomTableCompanion(isActive: Value(isActive ? 1 : 0)));
  }

  Future<int> deleteRoom(int id) async {
    return (delete(roomTable)..where((r) => r.id.equals(id))).go();
  }

  // ─── Clear Database ────────────────────────────────────────

  Future<void> clearAllData() async {
    await delete(equipmentTable).go();
    await delete(activityLogTable).go();
    await delete(inventoryLogTable).go();
    await delete(roomTable).go();
  }
}

// ─── Database Connection ──────────────────────────────────

QueryExecutor _openConnection() {
  return openConnection();
}

// ─── Singleton Instance ────────────────────────────────────

final database = AppDatabase();
