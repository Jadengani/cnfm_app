import 'dart:convert';
import 'package:drift/drift.dart';
import '../database/database.dart';
import '../models/equipment.dart';
import '../models/activity_log.dart';
import '../models/inventory_log.dart';
import '../models/room.dart';
import 'app_state_service.dart';

class DbService {
  static final DbService _instance = DbService._internal();
  final _db = database;

  factory DbService() => _instance;

  DbService._internal();

  // ─── Equipment Operations ───────────────────────────────────

  Future<List<Equipment>> getEquipment({
    String? search,
    bool? active,
    String? room,
  }) async {
    final equipmentData = await _db.getAllEquipment(
      search: search,
      active: active,
    );
    
    var equipmentList = equipmentData.map((e) {
      final qrData = jsonEncode({
        'app_id': 'cfnm_app',
        'equipment_id': e.id,
        'unit_name': e.unitName,
        'brand': e.brand,
        'room': e.room,
        'cabinet': e.cabinet,
      });
      return Equipment(
        id: e.id,
        unitName: e.unitName,
        brand: e.brand,
        description: e.description,
        room: e.room,
        cabinet: e.cabinet,
        isActive: e.isActive == 1,
        createdAt: e.createdAt?.toIso8601String(),
        qrData: qrData,
      );
    }).toList();

    if (room != null && room.isNotEmpty) {
      equipmentList = equipmentList.where((e) => e.room == room).toList();
    }

    return equipmentList;
  }

  Future<Equipment?> getEquipmentById(int id) async {
    final eq = await _db.getEquipmentById(id);
    if (eq == null) return null;
    return Equipment(
      id: eq.id,
      unitName: eq.unitName,
      brand: eq.brand,
      description: eq.description,
      room: eq.room,
      cabinet: eq.cabinet,
      isActive: eq.isActive == 1,
      createdAt: eq.createdAt?.toIso8601String(),
    );
  }

  Future<Map<String, dynamic>> registerEquipment({
    required String unitName,
    required String brand,
    String? description,
    required String room,
    required String cabinet,
    bool isActive = true,
  }) async {
    try {
      final trimmedUnitName = unitName.trim();
      // Check for duplicate unit name before inserting
      final existing = await _db.getEquipmentByUnitName(trimmedUnitName);
      if (existing != null) {
        return {
          'success': false,
          'error': 'An equipment with the unit name "$trimmedUnitName" already exists.',
        };
      }

      // Auto-create Room if it doesn't exist
      final trimmedRoom = room.trim();
      final existingRoom = await (_db.select(_db.roomTable)..where((r) => r.name.lower().equals(trimmedRoom.toLowerCase()))).getSingleOrNull();
      if (existingRoom == null) {
        await _db.insertRoom(name: trimmedRoom);
        await _db.insertActivityLog(
          actionType: 'add_room',
          details: 'Auto-created room "$trimmedRoom"',
          room: trimmedRoom,
        );
      }

      final id = await _db.insertEquipment(
        unitName: trimmedUnitName,
        brand: brand,
        description: description,
        room: room,
        cabinet: cabinet,
        isActive: isActive,
      );

      final qrData = jsonEncode({
        'app_id': 'cfnm_app', // App-specific identifier
        'equipment_id': id,
        'unit_name': trimmedUnitName,
        'brand': brand,
        'room': room,
        'cabinet': cabinet,
      });

      // Log the activity
      await _db.insertActivityLog(
        equipmentId: id,
        unitName: trimmedUnitName,
        brand: brand,
        actionType: 'add',
        room: room,
        cabinet: cabinet,
        performedBy: 'mobile',
      );

      AppStateService().notifyEquipmentUpdated();

      return {
        'success': true,
        'data': {
          'id': id,
          'unit_name': trimmedUnitName,
          'brand': brand,
          'qr_data': qrData,
        },
        'qr_data': qrData,
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  Future<Map<String, dynamic>> deleteEquipment({
    required int equipmentId,
  }) async {
    try {
      // Get unitName for the log before deleting
      final equipment = await _db.getEquipmentById(equipmentId);
      if (equipment == null) {
        return {'success': false, 'error': 'Equipment not found with that ID.'};
      }
      final unitName = equipment.unitName;
      final brand = equipment.brand;

      final rowsUpdated = await _db.setEquipmentActiveStatus(equipmentId, false);

      if (rowsUpdated > 0) {
        // Log the activity
        await _db.insertActivityLog(
          equipmentId: equipmentId,
          unitName: unitName,
          brand: brand,
          actionType: 'delete',
          room: equipment.room,
          cabinet: equipment.cabinet,
          performedBy: 'mobile',
        );
        AppStateService().notifyEquipmentUpdated();
        return {'success': true, 'message': 'Equipment deleted'};
      } else {
        return {
          'success': false,
          'error': 'Equipment not found',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  Future<Map<String, dynamic>> restoreEquipment({
    required int equipmentId,
  }) async {
    try {
      final equipment = await _db.getEquipmentById(equipmentId);
      if (equipment == null) {
        return {'success': false, 'error': 'Equipment not found with that ID.'};
      }

      final rowsUpdated = await _db.setEquipmentActiveStatus(equipmentId, true);

      if (rowsUpdated > 0) {
        await _db.insertActivityLog(
          equipmentId: equipmentId,
          unitName: equipment.unitName,
          brand: equipment.brand,
          actionType: 'restore',
          room: equipment.room,
          cabinet: equipment.cabinet,
          performedBy: 'mobile',
        );
        AppStateService().notifyEquipmentUpdated();
        return {'success': true, 'message': 'Equipment restored'};
      } else {
        return {'success': false, 'error': 'Failed to restore equipment.'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> renameEquipment({
    required int equipmentId,
    required String newUnitName,
    required String newBrand,
    String? newDescription,
    required String newRoom,
    required String newCabinet,
  }) async {
    try {
      // Find the equipment by its current details
      final equipmentData = await _db.getEquipmentById(equipmentId);

      if (equipmentData == null) {
        return {
          'success': false,
          'error': 'Equipment not found',
        };
      }

      // Check if the new unit name is already taken by another equipment
      if (equipmentData.unitName.toLowerCase().trim() != newUnitName.toLowerCase().trim()) {
        final existing = await _db.getEquipmentByUnitName(newUnitName);
        if (existing != null && existing.id != equipmentData.id) {
          return {
            'success': false,
            'error':
                'An equipment with the unit name "$newUnitName" already exists.',
          };
        }
      }

      final rowsUpdated = await _db.updateEquipment(
        equipmentData.id,
        unitName: newUnitName,
        brand: newBrand,
        description: newDescription,
        room: newRoom,
        cabinet: newCabinet,
      );

      if (rowsUpdated > 0) {
        // Log the activity
        await _db.insertActivityLog(
          equipmentId: equipmentData.id,
          unitName: newUnitName,
          brand: newBrand,
          actionType: 'rename',
          room: newRoom,
          cabinet: newCabinet,
          performedBy: 'mobile',
          details: jsonEncode({
            'old_unit_name': equipmentData.unitName,
            'old_brand': equipmentData.brand,
            'old_description': equipmentData.description,
            'old_room': equipmentData.room,
            'old_cabinet': equipmentData.cabinet,
          }),
        );
        AppStateService().notifyEquipmentUpdated();
        return {'success': true, 'message': 'Equipment updated'};
      } else {
        return {
          'success': false,
          'error': 'Failed to update equipment.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Database Error: $e',
      };
    }
  }

  // ─── Activity Log Operations ────────────────────────────────

  Future<List<ActivityLog>> getActivityLog({
    int? limit,
    String? actionType,
    String? search,
  }) async {
    // Use getFilteredActivityLogs to include filters and joined equipment data
    final logs = await _db.getFilteredActivityLogs(
      actionType: actionType,
      search: search,
    );
    
    // Apply limit in memory since the joined query retrieves all matching
    final filtered = limit != null ? logs.take(limit) : logs;

    return filtered.map((joined) {
      final log = joined.log;
      final equipment = joined.equipment;
      return ActivityLog(
              id: log.id,
              equipmentId: log.equipmentId,
              unitName: log.unitName ?? equipment?.unitName,
              brand: log.brand ?? equipment?.brand ?? '',
              actionType: log.actionType,
              performedAt: log.performedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
              performedBy: log.performedBy,
              details: log.details,
              room: log.room ?? equipment?.room,
              cabinet: log.cabinet ?? equipment?.cabinet,
              oldValue: null,
              newValue: null,
            );
    })
        .toList();
  }

  Future<void> addActivityLog({
    int? equipmentId,
    String? unitName,
    String? brand,
    required String actionType,
    String? performedBy,
    String? details,
    String? room,
    String? cabinet,
  }) async {
    await _db.insertActivityLog(
      equipmentId: equipmentId,
      unitName: unitName,
      brand: brand,
      actionType: actionType,
      performedBy: performedBy,
      details: details,
      room: room,
      cabinet: cabinet,
    );
  }

  // ─── Inventory Log Operations ───────────────────────────────

  Future<List<InventoryLog>> getInventoryLog({
    String? dateFrom,
    String? dateTo,
    int? equipmentId,
    String? search,
    String? roomName,
    String? actionType,
  }) async {
    // 1. Get inventory scan logs (from inventory_log_table)
    List<InventoryLogWithDetails> inventoryLogsRaw = [];
    if (actionType == null || actionType == 'scanned') {
      inventoryLogsRaw = await _db.getInventoryLog(
        dateFrom: dateFrom,
        dateTo: dateTo,
        equipmentId: equipmentId,
        search: search,
        roomName: roomName,
      );
    }
    
    final inventoryLogs = inventoryLogsRaw.map((joined) {
      final log = joined.log;
      final equipment = joined.equipment;
      return InventoryLog(
        id: log.id,
        equipmentId: log.equipmentId,
        // Prioritize the current equipment name, but fall back to the historical log name.
        unitName: equipment?.unitName ?? log.unitName ?? 'N/A',
        brand: equipment?.brand ?? log.brand ?? 'N/A',
        portTypeName: null,
        quantity: log.quantity,
        portCount: log.portCount,
        roomId: joined.room?.id,
        roomName: joined.room?.name ?? equipment?.room,
        rackSlot: log.rackSlot ?? equipment?.cabinet,
        loggedAt: log.loggedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
        loggedBy: log.loggedBy,
        status: 'scanned',
      );
    }).toList();

    // 2. Get management activity logs (from activity_log_table)
    List<ActivityLogWithEquipment> activityLogsRaw = [];
    if (actionType != 'scanned') {
      activityLogsRaw = await _db.getFilteredActivityLogs(
        dateFrom: dateFrom,
        dateTo: dateTo,
        search: search,
        roomName: roomName,
        actionType: actionType,
      );
    }
    
    final activityLogs = activityLogsRaw.map((joined) {
      final log = joined.log;
      final equipment = joined.equipment;
      return InventoryLog(
        // Use negative ID to avoid key collision in UI lists
        id: -log.id,
        equipmentId: log.equipmentId,
        // Prioritize the current equipment name, but fall back to the historical log name.
        unitName: equipment?.unitName ?? log.unitName ?? 'N/A',
        brand: equipment?.brand ?? log.brand ?? 'N/A',
        portTypeName: null,
        quantity: 0,
        portCount: 0,
        roomId: null,
        roomName: equipment?.room ?? log.room,
        rackSlot: equipment?.cabinet ?? log.cabinet,
        loggedAt: log.performedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
        loggedBy: log.performedBy,
        status: log.actionType,
      );
    }).toList();

    // 3. Combine and sort
    final allLogs = [...inventoryLogs, ...activityLogs];
    allLogs.sort((a, b) => b.loggedAt.compareTo(a.loggedAt));

    return allLogs;
  }

  Future<void> addInventoryLog({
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
    await _db.insertInventoryLog(
      equipmentId: equipmentId,
      unitName: unitName,
      brand: brand,
      quantity: quantity,
      portCount: portCount,
      roomId: roomId,
      rackSlot: rackSlot,
      notes: notes,
      loggedBy: loggedBy,
    );
  }

  // ─── Room Operations ───────────────────────────────────────

  Future<List<Room>> getRooms() async {
    final rooms = await _db.getAllRooms();
    return rooms
        .map((r) => Room(
              id: r.id,
              name: r.name,
              floor: r.floor,
              description: r.description,
              slotCount: r.slotCount,
              occupiedSlots: r.occupiedSlots,
            ))
        .toList();
  }

  Future<Map<String, dynamic>> addRoom({required String name, String? description}) async {
    try {
      final trimmedName = name.trim();
      if (trimmedName.isEmpty) {
        return {'success': false, 'error': 'Room name cannot be empty.'};
      }
      // Check for duplicate room name
      final existing = await (_db.select(_db.roomTable)..where((r) => r.name.lower().equals(trimmedName.toLowerCase()))).getSingleOrNull();
      if (existing != null) {
        return {'success': false, 'error': 'A room with the name "$trimmedName" already exists.'};
      }

      final id = await _db.insertRoom(name: trimmedName, description: description);
      
      await addActivityLog(
        actionType: 'add_room',
        details: 'Added room "$trimmedName"',
        room: trimmedName,
      );
      
      AppStateService().notifyEquipmentUpdated(); // To refresh room lists
      return {'success': true, 'data': {'id': id}};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteRoom({required int roomId}) async {
    try {
      final room = await (_db.select(_db.roomTable)..where((r) => r.id.equals(roomId))).getSingleOrNull();
      if (room == null) {
        return {'success': false, 'error': 'Room not found.'};
      }

      // Check if any equipment is using this room name.
      final equipmentInRoom = await (_db.select(_db.equipmentTable)..where((e) => e.room.equals(room.name) & e.isActive.equals(1))).get();
      if (equipmentInRoom.isNotEmpty) {
        return {'success': false, 'error': 'Cannot delete room. It is assigned to ${equipmentInRoom.length} equipment item(s).'};
      }

      final rowsUpdated = await _db.setRoomActiveStatus(roomId, false);
      if (rowsUpdated > 0) {
        await addActivityLog(
          actionType: 'delete_room',
          details: 'Deleted room "${room.name}"',
          room: room.name,
        );
        
        AppStateService().notifyEquipmentUpdated(); // To refresh room lists
        return {'success': true, 'message': 'Room deleted'};
      } else {
        return {'success': false, 'error': 'Failed to delete room.'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> restoreRoom({required int roomId}) async {
    try {
      final room = await (_db.select(_db.roomTable)..where((r) => r.id.equals(roomId))).getSingleOrNull();
      if (room == null) return {'success': false, 'error': 'Room not found.'};

      final rowsUpdated = await _db.setRoomActiveStatus(roomId, true);
      if (rowsUpdated > 0) {
        await addActivityLog(
          actionType: 'restore_room',
          details: 'Restored room "${room.name}"',
          room: room.name,
        );
        AppStateService().notifyEquipmentUpdated();
        return {'success': true, 'message': 'Room restored'};
      } else {
        return {'success': false, 'error': 'Failed to restore room.'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> addRack({
    required int roomId,
    required String rackId,
    int slots = 42,
  }) async {
    try {
      final room = await (_db.select(_db.roomTable)..where((r) => r.id.equals(roomId))).getSingleOrNull();
      if (room == null) {
        return {'success': false, 'error': 'Room not found.'};
      }

      // Update the room's total slot count
      final newSlotCount = room.slotCount + slots;
      await (_db.update(_db.roomTable)..where((r) => r.id.equals(roomId))).write(
        RoomTableCompanion(slotCount: Value(newSlotCount)),
      );

      // Log the creation of the rack so it can be found even when empty
      await addActivityLog(
        actionType: 'add_rack',
        details: 'Added rack "$rackId" to room "${room.name}"',
        room: room.name,
        cabinet: rackId,
      );

      AppStateService().notifyEquipmentUpdated();
      return {'success': true, 'message': 'Rack added and room slots updated.'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteRack({required int roomId, required String rackId}) async {
    try {
      final room = await (_db.select(_db.roomTable)..where((r) => r.id.equals(roomId))).getSingleOrNull();
      if (room == null) return {'success': false, 'error': 'Room not found.'};

      // Clear cabinet assignment for all equipment currently inside this rack
      final equipmentInRack = await (_db.select(_db.equipmentTable)..where((e) => e.room.equals(room.name) & e.cabinet.equals(rackId))).get();
      for (var eq in equipmentInRack) {
        await (_db.update(_db.equipmentTable)..where((e) => e.id.equals(eq.id))).write(const EquipmentTableCompanion(cabinet: Value('')));
      }

      // Delete the original add_rack log so it stops appearing as an empty rack
      await (_db.delete(_db.activityLogTable)..where((log) => log.actionType.equals('add_rack') & log.room.equals(room.name) & log.cabinet.equals(rackId))).go();

      await addActivityLog(
        actionType: 'delete_rack',
        details: 'Deleted rack "$rackId" from room "${room.name}"',
        room: room.name,
        cabinet: rackId,
      );

      AppStateService().notifyEquipmentUpdated();
      return {'success': true, 'message': 'Rack deleted'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> renameRack({
    required int roomId,
    required String oldRackId,
    required String newRackId,
  }) async {
    try {
      final room = await (_db.select(_db.roomTable)..where((r) => r.id.equals(roomId))).getSingleOrNull();
      if (room == null) return {'success': false, 'error': 'Room not found'};

      // Rename the cabinet label for all equipment currently inside
      final equipmentInRack = await (_db.select(_db.equipmentTable)..where((e) => e.room.equals(room.name) & e.cabinet.equals(oldRackId))).get();
      for (var eq in equipmentInRack) {
        await (_db.update(_db.equipmentTable)..where((e) => e.id.equals(eq.id))).write(EquipmentTableCompanion(cabinet: Value(newRackId)));
      }

      // Update the add_rack log history to match the new rack ID
      await (_db.update(_db.activityLogTable)..where((log) => log.actionType.equals('add_rack') & log.room.equals(room.name) & log.cabinet.equals(oldRackId))).write(ActivityLogTableCompanion(cabinet: Value(newRackId)));

      await addActivityLog(
        actionType: 'rename_rack',
        details: jsonEncode({
          'old_rack_id': oldRackId,
          'new_rack_id': newRackId,
        }),
        room: room.name,
        cabinet: newRackId,
      );

      AppStateService().notifyEquipmentUpdated();
      return {'success': true, 'message': 'Rack renamed'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getRackMap(int roomId) async {
    try {
      final room = await (_db.select(_db.roomTable)..where((r) => r.id.equals(roomId))).getSingleOrNull();
      if (room == null) return {'success': false, 'error': 'Room not found'};

      // Get all active equipment in this room
      final equipmentList = await (_db.select(_db.equipmentTable)..where((e) => e.room.equals(room.name) & e.isActive.equals(1))).get();
      
      // Group equipment by cabinet
      final Map<String, List<Map<String, dynamic>>> racks = {};
      
      for (var eq in equipmentList) {
        final cab = eq.cabinet;
        if (!racks.containsKey(cab)) {
          racks[cab] = [];
        }
        
        // Since we don't have explicit slot numbers in EquipmentTable, 
        // we auto-assign them sequentially based on the list order.
        int slotNum = racks[cab]!.length + 1;
        
        racks[cab]!.add({
          'id': eq.id, 
          'rack_id': cab,
          'slot_number': slotNum,
          'equipment_id': eq.id,
          'equipment_name': eq.unitName,
          'brand': eq.brand,
          'status': eq.isActive == 1 ? 'active' : 'inactive',
          'port_type': 'Generic',
          'assigned_at': eq.createdAt?.toIso8601String(),
        });
      }

      // Also find racks that were added via activity log but have no equipment yet.
      final rackAddLogs = await (_db.select(_db.activityLogTable)
            ..where((log) => log.actionType.equals('add_rack') & log.room.equals(room.name)))
          .get();

      for (final log in rackAddLogs) {
        if (log.cabinet != null && !racks.containsKey(log.cabinet!)) {
          racks[log.cabinet!] = [];
        }
      }
      
      return {
        'success': true,
        'racks': racks
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<List<Equipment>> getUnassignedEquipment() async {
    final equipmentData = await (_db.select(_db.equipmentTable)..where((e) => (e.cabinet.equals('') | e.cabinet.isNull()) & e.isActive.equals(1))).get();
    return equipmentData.map((e) => Equipment(
      id: e.id,
      unitName: e.unitName,
      brand: e.brand,
      description: e.description,
      room: e.room,
      cabinet: e.cabinet,
      isActive: e.isActive == 1,
      createdAt: e.createdAt?.toIso8601String(),
    )).toList();
  }

  Future<Map<String, dynamic>> assignSlot({
    required int roomId,
    required String rackId,
    required int slotNumber,
    required int equipmentId,
  }) async {
    try {
      final room = await (_db.select(_db.roomTable)..where((r) => r.id.equals(roomId))).getSingleOrNull();
      final eq = await getEquipmentById(equipmentId);
      if (room == null || eq == null) return {'success': false, 'error': 'Not found'};
      
      await (_db.update(_db.equipmentTable)..where((e) => e.id.equals(equipmentId))).write(
        EquipmentTableCompanion(room: Value(room.name), cabinet: Value(rackId))
      );
      
      await addActivityLog(
        equipmentId: equipmentId,
        unitName: eq.unitName,
        brand: eq.brand,
        actionType: 'assign_equipment',
        details: 'Assigned to rack "$rackId" in room "${room.name}"',
        room: room.name,
        cabinet: rackId,
      );
      
      AppStateService().notifyEquipmentUpdated();
      return {'success': true, 'message': 'Assigned successfully'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> unassignSlot({
    required int roomId,
    required String rackId,
    required int slotNumber,
  }) async {
    try {
      final room = await (_db.select(_db.roomTable)..where((r) => r.id.equals(roomId))).getSingleOrNull();
      if (room == null) return {'success': false, 'error': 'Room not found'};

      final equipmentInRack = await (_db.select(_db.equipmentTable)..where((e) => e.room.equals(room.name) & e.cabinet.equals(rackId))).get();
      if (slotNumber > 0 && slotNumber <= equipmentInRack.length) {
        final eq = equipmentInRack[slotNumber - 1];
        await (_db.update(_db.equipmentTable)..where((e) => e.id.equals(eq.id))).write(const EquipmentTableCompanion(cabinet: Value('')));
        
        await addActivityLog(
          equipmentId: eq.id, unitName: eq.unitName, brand: eq.brand,
          actionType: 'unassign_equipment', details: 'Unassigned from rack "$rackId" in room "${room.name}"',
          room: room.name, cabinet: '',
        );
      }
      
      AppStateService().notifyEquipmentUpdated();
      return {'success': true, 'message': 'Unassigned successfully'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ─── Database Management ───────────────────────────────────

  Future<void> clearActivityLogs() async {
    await _db.delete(_db.activityLogTable).go();
  }

  Future<void> clearDatabase() async {
    await _db.clearAllData();
  }

  Future<void> close() async {
    await _db.close();
  }
}
