import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/constants.dart';
import '../models/equipment.dart';
import '../models/inventory_log.dart';
import '../models/activity_log.dart';
import '../models/room.dart';
import 'db_service.dart';

class ApiService {
  static final _client = http.Client();
  static final _db = DbService();
  static const bool _useLocalDb = true; // Toggle for local SQLite vs API

  // ── Equipment ──────────────────────────────────────────────

  static Future<List<Equipment>> getEquipment({
    String? search,
    bool? active,
  }) async {
    if (_useLocalDb) {
      return _db.getEquipment(search: search, active: active);
    }
    
    final params = <String, String>{};
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (active != null) params['active'] = active ? '1' : '0';
    final uri = Uri.parse(kApiEquipment).replace(queryParameters: params);
    final res  = await _client.get(uri);
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['success'] != true) return [];
    return (json['data'] as List).map((e) => Equipment.fromJson(e)).toList();
  }

  static Future<Equipment?> getEquipmentById(int id) async {
    if (_useLocalDb) {
      return _db.getEquipmentById(id);
    }
    
    final uri = Uri.parse('$kApiEquipment?id=$id');
    final res  = await _client.get(uri);
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['success'] != true) return null;
    return Equipment.fromJson(json['data']);
  }

  static Future<Map<String, dynamic>> registerEquipment({
    required String unitName,
    required String brand,
    String? description,
    required String room,
    required String cabinet,
    bool isActive = true,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.registerEquipment(
        unitName: unitName,
        brand: brand,
        description: description,
        room: room,
        cabinet: cabinet,
        isActive: isActive,
      );
    }
    
    final res = await _client.post(
      Uri.parse(kApiEquipment),
      body: {
        'action':       'register',
        'unit_name':    unitName,
        'brand':        brand,
        'description':  description ?? '',
        'room':         room,
        'cabinet':      cabinet,
        'is_active':    isActive ? '1' : '0',
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> restoreEquipment({
    required int equipmentId,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.restoreEquipment(equipmentId: equipmentId);
    }
    
    final res = await _client.post(
      Uri.parse(kApiEquipment),
      body: {
        'action':       'restore',
        'id':           equipmentId.toString(),
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> deleteEquipment({
    required int equipmentId,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.deleteEquipment(equipmentId: equipmentId);
    }
    
    final res = await _client.post(
      Uri.parse(kApiEquipment),
      body: {
        'action':       'delete',
        'id':           equipmentId.toString(),
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> renameEquipment({
    required int equipmentId,
    required String newUnitName,
    required String newBrand,
    String? newDescription,
    required String newRoom,
    required String newCabinet,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.renameEquipment(
        equipmentId: equipmentId,
        newUnitName: newUnitName,
        newBrand: newBrand,
        newDescription: newDescription,
        newRoom: newRoom,
        newCabinet: newCabinet,
      );
    }
    
    final res = await _client.post(
      Uri.parse(kApiEquipment),
      body: {
        'action':           'rename',
        'id':               equipmentId.toString(),
        'new_unit_name':    newUnitName,
        'new_brand':        newBrand,
        'new_description':  newDescription ?? '',
        'new_room':         newRoom,
        'new_cabinet':      newCabinet,
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ── Scan ───────────────────────────────────────────────────

  static Future<Map<String, dynamic>> postScan({
    required String qrData,
    required int quantity,
    required int portCount,
    String? roomId,
    String? rackSlot,
    String loggedBy = 'mobile',
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      try {
        final decoded = jsonDecode(qrData) as Map<String, dynamic>;
        if (decoded['app_id'] != 'cfnm_app' || decoded['equipment_id'] == null) {
          return {'success': false, 'error': 'Invalid or unrecognized QR Code.'};
        }
        final equipmentId = decoded['equipment_id'] as int;
        final unitName = decoded['unit_name'] as String?;
        final brand = decoded['brand'] as String?;
        final cabinetFromQr = decoded['cabinet'] as String?;
        final roomFromQr = decoded['room'] as String?;

        // Check previous values to see if an update actually occurred
        final recentLogs = await _db.getInventoryLog(equipmentId: equipmentId, actionType: 'scanned');
        final lastScan = recentLogs.isNotEmpty ? recentLogs.first : null;
        final bool valuesChanged = lastScan != null && (lastScan.quantity != quantity || lastScan.portCount != portCount);

        await _db.addInventoryLog(
          equipmentId: equipmentId,
          unitName: unitName,
          brand: brand,
          quantity: quantity,
          portCount: portCount,
          roomId: int.tryParse(roomId ?? ''),
          rackSlot: (rackSlot != null && rackSlot.isNotEmpty) ? rackSlot : cabinetFromQr,
          notes: 'Scanned via mobile app',
          loggedBy: loggedBy,
        );

        if (valuesChanged) {
          await _db.addActivityLog(
            equipmentId: equipmentId,
            unitName: unitName,
            brand: brand,
            actionType: 'update',
            performedBy: loggedBy,
            details: 'Scan update: Qty ${lastScan!.quantity} -> $quantity, Ports ${lastScan.portCount} -> $portCount',
            room: roomFromQr,
            cabinet: (rackSlot != null && rackSlot.isNotEmpty) ? rackSlot : cabinetFromQr,
          );
        }

        return {'success': true, 'message': 'Log added locally.'};
      } catch (e) {
        // This can happen if qrData is not valid JSON
        return {'success': false, 'error': 'Failed to parse QR code or save log: $e'};
      }
    }

    final res = await _client.post(
      Uri.parse(kApiScan),
      body: {
        'qr_data':    qrData,
        'quantity':   quantity.toString(),
        'port_count': portCount.toString(),
        'room_id':    roomId ?? '',
        'rack_slot':  rackSlot ?? '',
        'logged_by':  loggedBy,
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ── Inventory Log ──────────────────────────────────────────

  static Future<List<InventoryLog>> getInventoryLog({
    String? dateFrom,
    String? dateTo,
    int? equipmentId,
    String? search,
    String? roomName,
    String? actionType,
  }) async {
    if (_useLocalDb) {
      return _db.getInventoryLog(
        dateFrom: dateFrom,
        dateTo: dateTo,
        equipmentId: equipmentId,
        search: search,
        roomName: roomName,
        actionType: actionType,
      );
    }
    
    final params = <String, String>{};
    if (dateFrom != null) params['date_from'] = dateFrom;
    if (dateTo != null)   params['date_to']   = dateTo;
    if (equipmentId != null) params['equipment_id'] = equipmentId.toString();
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (roomName != null) params['room_name'] = roomName;
    if (actionType != null) params['action_type'] = actionType;
    final uri = Uri.parse(kApiInventory).replace(queryParameters: params);
    final res  = await _client.get(uri);
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['success'] != true) return [];
    return (json['data'] as List).map((e) => InventoryLog.fromJson(e)).toList();
  }

  // ── Activity Log ───────────────────────────────────────────

  static Future<List<ActivityLog>> getActivityLog({
    String? action,
    String? search,
    int limit = 50,
  }) async {
    if (_useLocalDb) {
      return _db.getActivityLog(limit: limit, actionType: action, search: search);
    }
    
    final params = <String, String>{'limit': limit.toString()};
    if (action != null && action.isNotEmpty) params['action'] = action;
    if (search != null && search.isNotEmpty) params['search'] = search;
    final uri = Uri.parse(kApiActivity).replace(queryParameters: params);
    final res  = await _client.get(uri);
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['success'] != true) return [];
    return (json['data'] as List).map((e) => ActivityLog.fromJson(e)).toList();
  }

  static Future<Map<String, dynamic>> clearActivityLogs({bool forceRemote = false}) async {
    if (_useLocalDb && !forceRemote) {
      await _db.clearActivityLogs();
      return {'success': true, 'message': 'Logs cleared locally.'};
    }

    final res = await _client.post(
      Uri.parse(kApiActivity),
      body: {
        'action': 'clear',
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ── Rooms / Rack Map ───────────────────────────────────────

  static Future<List<Room>> getRooms() async {
    if (_useLocalDb) {
      return _db.getRooms();
    }
    
    final res  = await _client.get(Uri.parse(kApiRooms));
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['success'] != true) return [];
    return (json['data'] as List).map((e) => Room.fromJson(e)).toList();
  }

  static Future<Map<String, dynamic>> addRoom({
    required String name,
    String? description,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.addRoom(name: name, description: description);
    }

    final res = await _client.post(
      Uri.parse(kApiRooms),
      body: {'action': 'add_room', 'name': name, 'description': description ?? ''},
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> deleteRoom({
    required int roomId,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.deleteRoom(roomId: roomId);
    }

    final res = await _client.post(
      Uri.parse(kApiRooms),
      body: {'action': 'delete_room', 'id': roomId.toString()},
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> restoreRoom({
    required int roomId,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.restoreRoom(roomId: roomId);
    }

    final res = await _client.post(
      Uri.parse(kApiRooms),
      body: {'action': 'restore_room', 'id': roomId.toString()},
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> getRackMap(int roomId) async {
    if (_useLocalDb) {
      return _db.getRackMap(roomId);
    }

    final uri = Uri.parse('$kApiRooms?room_id=$roomId');
    final res  = await _client.get(uri);
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<List<Equipment>> getUnassignedEquipment() async {
    if (_useLocalDb) {
      return _db.getUnassignedEquipment();
    }

    final uri = Uri.parse('$kApiRooms?action=unassigned_equipment');
    final res  = await _client.get(uri);
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    if (json['success'] != true) return [];
    return (json['data'] as List).map((e) => Equipment.fromJson(e)).toList();
  }

  static Future<Map<String, dynamic>> assignSlot({
    required int roomId,
    required String rackId,
    required int slotNumber,
    required int equipmentId,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.assignSlot(roomId: roomId, rackId: rackId, slotNumber: slotNumber, equipmentId: equipmentId);
    }

    final res = await _client.post(
      Uri.parse(kApiRooms),
      body: {
        'action':       'assign',
        'room_id':      roomId.toString(),
        'rack_id':      rackId,
        'slot_number':  slotNumber.toString(),
        'equipment_id': equipmentId.toString(),
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> unassignSlot({
    required int roomId,
    required String rackId,
    required int slotNumber,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.unassignSlot(roomId: roomId, rackId: rackId, slotNumber: slotNumber);
    }

    final res = await _client.post(
      Uri.parse(kApiRooms),
      body: {
        'action':      'unassign',
        'room_id':     roomId.toString(),
        'rack_id':     rackId,
        'slot_number': slotNumber.toString(),
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> addRack({
    required int roomId,
    required String rackId,
    int slots = 42,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.addRack(roomId: roomId, rackId: rackId, slots: slots);
    }

    final res = await _client.post(
      Uri.parse(kApiRooms),
      body: {
        'action':  'add_rack',
        'room_id': roomId.toString(),
        'rack_id': rackId,
        'slots':   slots.toString(),
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> deleteRack({
    required int roomId,
    required String rackId,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.deleteRack(roomId: roomId, rackId: rackId);
    }

    final res = await _client.post(
      Uri.parse(kApiRooms),
      body: {
        'action':  'delete_rack',
        'room_id': roomId.toString(),
        'rack_id': rackId,
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> renameRack({
    required int roomId,
    required String oldRackId,
    required String newRackId,
    bool forceRemote = false,
  }) async {
    if (_useLocalDb && !forceRemote) {
      return _db.renameRack(roomId: roomId, oldRackId: oldRackId, newRackId: newRackId);
    }

    final res = await _client.post(
      Uri.parse(kApiRooms),
      body: {
        'action':      'rename_rack',
        'room_id':     roomId.toString(),
        'old_rack_id': oldRackId,
        'new_rack_id': newRackId,
      },
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ── Sync ───────────────────────────────────────────────────

  /// Uploads local equipment and inventory scans to the remote server.
  static Future<Map<String, dynamic>> syncLocalToRemote() async {
    if (!_useLocalDb) {
      return {'success': false, 'error': 'App is already in remote mode.'};
    }

    try {
      int equipmentSynced = 0;
      int scansSynced = 0;

      // 1. Sync Equipment (Upsert)
      final localEquipment = await _db.getEquipment();
      for (final eq in localEquipment) {
        // We attempt to register (which acts as create).
        // Note: Logic on server should handle "if exists" gracefully or we ignore duplicates.
        await registerEquipment(
          unitName: eq.unitName,
          brand: eq.brand,
          description: eq.description,
          room: eq.room,
          cabinet: eq.cabinet,
          isActive: eq.isActive,
          forceRemote: true,
        );
        equipmentSynced++;
      }

      // 2. Sync Inventory Logs (Scans)
      // We get all logs and filter for only 'scanned' items (actual inventory checks)
      final logs = await _db.getInventoryLog();
      for (final log in logs) {
        if (log.status == 'scanned' && log.equipmentId != null) {
          // Reconstruct a minimal QR data payload required by postScan
          final qrPayload = jsonEncode({
            'app_id': 'cfnm_app',
            'equipment_id': log.equipmentId,
            'unit_name': log.unitName,
            'brand': log.brand,
          });

          await postScan(
            qrData: qrPayload,
            quantity: log.quantity,
            portCount: log.portCount,
            roomId: log.roomId?.toString(),
            rackSlot: log.rackSlot,
            loggedBy: log.loggedBy ?? 'sync',
            forceRemote: true,
          );
          scansSynced++;
        }
      }

      return {
        'success': true, 
        'message': 'Sync complete: $equipmentSynced equipment, $scansSynced scans uploaded.'
      };
    } catch (e) {
      return {'success': false, 'error': 'Sync failed: $e'};
    }
  }
}
