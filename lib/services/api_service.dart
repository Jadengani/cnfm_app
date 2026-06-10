import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_models.dart';
import 'firestore_service.dart';

class ApiService {
  static final FirestoreService _db = FirestoreService();
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static final CollectionReference _usersCollection = _firestore.collection('users');
  static String currentUser = 'Unknown User';
  static bool isAdmin = false;

  // ── Equipment ──────────────────────────────────────────────

  static Future<List<Equipment>> getEquipment({
    String? search,
    bool? active,
  }) async {
    try {
      var query = _firestore.collection('equipment').orderBy('created_at', descending: true);
      final snap = await query.get();
      var eq = snap.docs.map((doc) => Equipment.fromMap(doc.id, doc.data() as Map<String, dynamic>)).toList();
      
      if (active != null) {
        eq = eq.where((e) => e.isActive == active).toList();
      }
      if (search != null && search.isNotEmpty) {
        final s = search.toLowerCase();
        eq = eq.where((e) => e.unitName.toLowerCase().contains(s) || e.manufacturer.toLowerCase().contains(s)).toList();
      }
      return eq;
    } catch (_) {
      return await _db.getAllEquipment(search: search, active: active);
    }
  }

  static Future<Equipment?> getEquipmentById(dynamic id) async {
    try {
      // Fetch directly from Firestore by Document ID to bypass any hidden queries that require composite indexes
      final doc = await _firestore.collection('equipment').doc(id.toString()).get();
      if (doc.exists && doc.data() != null) {
        return Equipment.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }
    } catch (_) {}
    return await _db.getEquipmentById(id.toString());
  }

  static Future<Map<String, dynamic>> registerEquipment({
    required String unitName,
    required String manufacturer,
    String? description,
    required String room,
    required String cabinet,
    bool isActive = true,
  }) async {
    try {
      // Add document manually to get the auto-generated ID for the QR code
      final docRef = await _firestore.collection('equipment').add({
        'unit_name': unitName,
        'manufacturer': manufacturer,
        'description': description ?? '',
        'room': room,
        'cabinet': cabinet,
        'is_active': isActive,
        'quantity': 0,
        'port_count': 0,
        'ports_data': [],
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        // Initialize advanced details fields
        'unique_id': '',
        'site': '',
        'activity_id': '',
        'expansion_id': '',
        'model': '',
        'type': '',
        'slot_no': '',
        'card_no': '',
        'port_no': '',
        'with_subcards': false,
        'number_of_cards': 0,
        'board_name': '',
        'part_number': '',
        'serial_number': '',
        'asset_number': '',
      });
      
      final qrPayload = jsonEncode({
        'app_id': 'cfnm_app',
        'equipment_id': docRef.id,
        'unit_name': unitName,
        'manufacturer': manufacturer,
        'room': room,
        'cabinet': cabinet,
      });

      // Save QR data back to the equipment doc
      await docRef.update({'qr_data': qrPayload});

      // Auto-create room and cabinet if they don't exist yet
      await _ensureRoomAndRackExist(room, cabinet);

      // Auto-assign equipment to the next available slot in the rack
      await _autoAssignEquipmentToRack(docRef.id, room, cabinet);

      // Log the registration activity
      await _firestore.collection('activity_logs').add({
        'equipment_id': docRef.id,
        'unit_name': unitName,
        'manufacturer': manufacturer,
        'action_type': 'registered',
        'performed_by': currentUser,
        'performed_at': FieldValue.serverTimestamp(),
        'room': room,
        'cabinet': cabinet,
      });

      // Log to inventory
      await _firestore.collection('inventory_logs').add({
        'equipment_id': docRef.id,
        'unit_name': unitName,
        'manufacturer': manufacturer,
        'quantity': 0,
        'port_count': 0,
        'room_name': room,
        'rack_slot': cabinet,
        'notes': 'Equipment registered',
        'logged_by': currentUser,
        'logged_at': FieldValue.serverTimestamp(),
        'status': 'registered',
      });

      return {'success': true, 'qr_data': qrPayload};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> restoreEquipment({
    required dynamic equipmentId,
    String? details,
    String? fallbackUnitName,
    String? fallbackManufacturer,
    String? fallbackRoom,
    String? fallbackCabinet,
  }) async {
    try {
      String? unitName = fallbackUnitName;
      String? manufacturer = fallbackManufacturer;
      String? room = fallbackRoom;
      String? cabinet = fallbackCabinet;
      String? description = '';

      if (details != null && details.startsWith('{')) {
        try {
          final eqDetails = jsonDecode(details) as Map<String, dynamic>;
          unitName = eqDetails['unit_name'] as String? ?? unitName;
          manufacturer = eqDetails['manufacturer'] as String? ?? manufacturer;
          room = eqDetails['room'] as String? ?? room;
          cabinet = eqDetails['cabinet'] as String? ?? cabinet;
          description = eqDetails['description'] as String? ?? description;
        } catch (_) {}
      }

      if (unitName == null || unitName.isEmpty || manufacturer == null || room == null || cabinet == null) {
        return {'success': false, 'error': 'Cannot restore: Incomplete equipment details.'};
      }

      // --- NEW: Find last inventory state before deletion ---
      int lastQty = 0;
      int lastPorts = 0;
      List<Map<String, dynamic>> lastPortsData = [];
      final invSnap = await _firestore.collection('inventory_logs')
          .where('equipment_id', isEqualTo: equipmentId.toString())
          .get();
      if (invSnap.docs.isNotEmpty) {
        final docs = invSnap.docs.toList();
        docs.sort((a, b) {
          final t1 = (a.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
          final t2 = (b.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
          return t2.compareTo(t1); // Descending
        });
        
        for (final doc in docs) {
          final data = doc.data() as Map<String, dynamic>?;
          if (data != null && data['status'] != 'deleted') {
            lastQty = data['quantity'] ?? 0;
            lastPorts = data['port_count'] ?? 0;
            if (data['ports_data'] != null) {
              lastPortsData = List<Map<String, dynamic>>.from(data['ports_data']);
            }
            break;
          }
        }
      }
      // --- END NEW ---

      // Re-create the document using .set() since it was hard-deleted.
      await _firestore.collection('equipment').doc(equipmentId.toString()).set({
        'unit_name': unitName,
        'manufacturer': manufacturer,
        'description': description ?? '',
        'room': room,
        'cabinet': cabinet,
        'is_active': true,
        'quantity': lastQty,
        'port_count': lastPorts,
        'ports_data': lastPortsData,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });

      // Re-generate and save QR data
      final qrPayload = jsonEncode({
        'app_id': 'cfnm_app',
        'equipment_id': equipmentId,
        'unit_name': unitName,
        'manufacturer': manufacturer,
        'room': room,
        'cabinet': cabinet,
      });
      await _firestore.collection('equipment').doc(equipmentId.toString()).update({'qr_data': qrPayload});

      // Log the 'retrieved' activity
      await _firestore.collection('activity_logs').add({
        'equipment_id': equipmentId.toString(),
        'unit_name': unitName,
        'manufacturer': manufacturer,
        'action_type': 'retrieved',
        'performed_by': currentUser,
        'performed_at': FieldValue.serverTimestamp(),
        'room': room,
        'cabinet': cabinet,
      });

      // Create a new inventory log for the retrieved item
      await _firestore.collection('inventory_logs').add({
        'equipment_id': equipmentId.toString(),
        'unit_name': unitName,
        'manufacturer': manufacturer,
        'quantity': lastQty,
        'port_count': lastPorts,
        'room_name': room,
        'rack_slot': cabinet,
        'notes': 'Equipment retrieved',
        'logged_by': currentUser,
        'logged_at': FieldValue.serverTimestamp(),
        'status': 'retrieved',
        'ports_data': lastPortsData,
      });

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteEquipment({
    required dynamic equipmentId,
  }) async {
    try {
      final eq = await getEquipmentById(equipmentId);
            
      await _db.deleteEquipmentById(equipmentId.toString());
      await _firestore.collection('equipment').doc(equipmentId.toString()).delete();
      
      // Auto-unassign from racks to prevent dead slots
      final slotsSnap = await _firestore.collection('rack_slots')
          .where('equipment_id', isEqualTo: equipmentId.toString())
          .get();
      for(final doc in slotsSnap.docs) {
        await doc.reference.delete();
      }

      if (eq != null) {
        final detailsJson = jsonEncode({
          'unit_name': eq.unitName,
          'manufacturer': eq.manufacturer,
          'room': eq.room,
          'cabinet': eq.cabinet,
          'description': eq.description,
        });

        await _firestore.collection('activity_logs').add({
          'equipment_id': equipmentId.toString(),
          'unit_name': eq.unitName,
          'manufacturer': eq.manufacturer,
          'action_type': 'deleted',
          'performed_by': currentUser,
          'performed_at': FieldValue.serverTimestamp(),
          'room': eq.room,
          'cabinet': eq.cabinet,
          'details': detailsJson,
        });

        // Preserve quantity and ports from previous logs
        int lastQty = 0;
        int lastPorts = 0;
        List<Map<String, dynamic>> lastPortsData = [];
        final invSnap = await _firestore.collection('inventory_logs')
            .where('equipment_id', isEqualTo: equipmentId.toString())
            .get();
        if (invSnap.docs.isNotEmpty) {
          final docs = invSnap.docs.toList();
          if (docs.length > 1) {
            docs.sort((a, b) {
              final t1 = (a.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
              final t2 = (b.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
              return t2.compareTo(t1); // Descending
            });
          }
          for (final doc in docs) {
            final data = doc.data() as Map<String, dynamic>?;
            if (data != null && data['status'] != 'deleted') {
              lastQty = data['quantity'] ?? 0;
              lastPorts = data['port_count'] ?? 0;
              if (data['ports_data'] != null) {
                lastPortsData = List<Map<String, dynamic>>.from(data['ports_data']);
              }
              break;
            }
          }
        }

        await _firestore.collection('inventory_logs').add({
          'equipment_id': equipmentId.toString(),
          'unit_name': eq.unitName,
          'manufacturer': eq.manufacturer,
          'quantity': lastQty,
          'port_count': lastPorts,
          'ports_data': lastPortsData,
          'room_name': eq.room,
          'rack_slot': eq.cabinet,
          'notes': 'Equipment deleted',
          'logged_by': currentUser,
          'logged_at': FieldValue.serverTimestamp(),
          'status': 'deleted',
        });
      }

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> renameEquipment({
    required dynamic equipmentId,
    required String newUnitName,
    required String newManufacturer,
    String? newDescription,
    required String newRoom,
    required String newCabinet,
    bool isUndo = false,
  }) async {
    try {
      final oldEq = await getEquipmentById(equipmentId);

      final newQrPayload = jsonEncode({
        'app_id': 'cfnm_app',
        'equipment_id': equipmentId.toString(),
        'unit_name': newUnitName,
        'manufacturer': newManufacturer,
        'room': newRoom,
        'cabinet': newCabinet,
      });

      await _firestore.collection('equipment').doc(equipmentId.toString()).update({
        'unit_name': newUnitName,
        'manufacturer': newManufacturer,
        'description': newDescription ?? '',
        'room': newRoom,
        'cabinet': newCabinet,
        'qr_data': newQrPayload,
        'updated_at': FieldValue.serverTimestamp(),
      });

      if (oldEq != null) {
        // Check if the physical location was changed during the rename
        bool locationChanged = oldEq.room != newRoom || oldEq.cabinet != newCabinet;

        if (locationChanged) {
          // 1. Remove equipment from its old slot
          final slotSnap = await _firestore.collection('rack_slots')
              .where('equipment_id', isEqualTo: equipmentId.toString())
              .get();
          for (final doc in slotSnap.docs) {
            await doc.reference.delete();
          }
          // 2. Ensure new location exists and auto-assign
          await _ensureRoomAndRackExist(newRoom, newCabinet);
          await _autoAssignEquipmentToRack(equipmentId.toString(), newRoom, newCabinet);
        }

        final detailsJson = jsonEncode({
          'old_unit_name': oldEq.unitName,
          'old_manufacturer': oldEq.manufacturer,
          'old_room': oldEq.room,
          'old_cabinet': oldEq.cabinet,
          'old_description': oldEq.description,
        });
        await _firestore.collection('activity_logs').add({
          'equipment_id': equipmentId.toString(),
          'unit_name': newUnitName,
          'manufacturer': newManufacturer,
          'action_type': isUndo ? 'undo_rename' : 'renamed',
          'performed_by': currentUser,
          'performed_at': FieldValue.serverTimestamp(),
          'room': newRoom,
          'cabinet': newCabinet,
          'details': detailsJson,
        });

        // Preserve quantity and ports from previous logs
        int lastQty = 0;
        int lastPorts = 0;
        List<Map<String, dynamic>> lastPortsData = [];
        final invSnap = await _firestore.collection('inventory_logs')
            .where('equipment_id', isEqualTo: equipmentId.toString())
            .get();
        if (invSnap.docs.isNotEmpty) {
          final docs = invSnap.docs.toList();
          if (docs.length > 1) {
            docs.sort((a, b) {
              final t1 = (a.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
              final t2 = (b.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
              return t2.compareTo(t1); // Descending
            });
          }
          for (final doc in docs) {
            final data = doc.data() as Map<String, dynamic>?;
            if (data != null && data['status'] != 'deleted') {
              lastQty = data['quantity'] ?? 0;
              lastPorts = data['port_count'] ?? 0;
              if (data['ports_data'] != null) {
                lastPortsData = List<Map<String, dynamic>>.from(data['ports_data']);
              }
              break;
            }
          }
        }

        await _firestore.collection('inventory_logs').add({
          'equipment_id': equipmentId.toString(),
          'unit_name': newUnitName,
          'manufacturer': newManufacturer,
          'quantity': lastQty,
          'port_count': lastPorts,
          'ports_data': lastPortsData,
          'room_name': newRoom,
          'rack_slot': newCabinet,
          'notes': isUndo ? 'Equipment rename retrieved' : 'Equipment renamed',
          'logged_by': currentUser,
          'logged_at': FieldValue.serverTimestamp(),
          'status': isUndo ? 'undo_rename' : 'renamed',
        });
      }

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateInventory({
    required dynamic equipmentId,
    required int quantity,
    required int portCount,
    List<Map<String, dynamic>>? portsData,
  }) async {
    try {
      final eq = await getEquipmentById(equipmentId);
      if (eq == null) {
        return {'success': false, 'error': 'Equipment not found.'};
      }

      await _firestore.collection('inventory_logs').add({
        'equipment_id': equipmentId.toString(),
        'unit_name': eq.unitName,
        'manufacturer': eq.manufacturer,
        'quantity': quantity,
        'port_count': portCount,
        'room_name': eq.room,
        'rack_slot': eq.cabinet,
        'notes': 'Manual inventory update',
        'logged_by': currentUser,
        'logged_at': FieldValue.serverTimestamp(),
        'status': 'updated',
        if (portsData != null && portsData.isNotEmpty) 'ports_data': portsData,
      });

      await _firestore.collection('equipment').doc(equipmentId.toString()).update({
        'quantity': quantity,
        'port_count': portCount,
        'ports_data': portsData ?? [],
        'updated_at': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('activity_logs').add({
        'equipment_id': equipmentId.toString(),
        'unit_name': eq.unitName,
        'manufacturer': eq.manufacturer,
        'action_type': 'update',
        'performed_by': currentUser,
        'performed_at': FieldValue.serverTimestamp(),
        'details': 'Manual inventory update. Qty: $quantity, Ports: $portCount',
        'room': eq.room,
        'cabinet': eq.cabinet,
      });

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateEquipmentDetails({
    required String equipmentId,
    required Map<String, dynamic> newData,
  }) async {
    try {
      final oldEq = await getEquipmentById(equipmentId);
      if (oldEq == null) {
        return {'success': false, 'error': 'Equipment not found.'};
      }

      // Check for location change
      final newRoom = newData['room'] as String? ?? oldEq.room;
      final newCabinet = newData['cabinet'] as String? ?? oldEq.cabinet;
      bool locationChanged = oldEq.room != newRoom || oldEq.cabinet != newCabinet;

      if (locationChanged) {
        // Unassign from old slot
        final slotSnap = await _firestore.collection('rack_slots')
            .where('equipment_id', isEqualTo: equipmentId)
            .get();
        for (final doc in slotSnap.docs) {
          await doc.reference.delete();
        }
        // Ensure new location exists and auto-assign
        await _ensureRoomAndRackExist(newRoom, newCabinet);
        await _autoAssignEquipmentToRack(equipmentId, newRoom, newCabinet);
      }

      await _firestore.collection('equipment').doc(equipmentId).update({
        ...newData,
        'updated_at': FieldValue.serverTimestamp(),
      });

      // Log activity
      await _firestore.collection('activity_logs').add({
        'equipment_id': equipmentId,
        'unit_name': newData['unit_name'] ?? oldEq.unitName,
        'manufacturer': newData['manufacturer'] ?? oldEq.manufacturer,
        'action_type': 'update',
        'performed_by': currentUser,
        'performed_at': FieldValue.serverTimestamp(),
        'details': 'Equipment details updated from Rack Map.',
        'room': newRoom,
        'cabinet': newCabinet,
      });

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ── Scan ───────────────────────────────────────────────────

  static Future<Map<String, dynamic>> postScan({
    required String qrData,
    required int quantity,
    required int portCount,
    List<Map<String, dynamic>>? portsData,
    String? roomId,
    String? rackSlot,
    String? loggedBy,
  }) async {
    try {
      final decoded = jsonDecode(qrData) as Map<String, dynamic>;
      if (decoded['app_id'] != 'cfnm_app' || decoded['equipment_id'] == null) {
        return {'success': false, 'error': 'Invalid or unrecognized QR Code.'};
      }
      
      final equipmentId = decoded['equipment_id'].toString();
      final unitName = decoded['unit_name']?.toString();
      final manufacturer = decoded['manufacturer']?.toString();
      final cabinetFromQr = decoded['cabinet']?.toString();
      final roomFromQr = decoded['room']?.toString();

      // Save Inventory Log directly to firestore
      await _firestore.collection('inventory_logs').add({
        'equipment_id': equipmentId,
        'unit_name': unitName ?? '',
        'manufacturer': manufacturer ?? '',
        'quantity': quantity,
        'port_count': portCount,
        'room_id': roomId,
        'room_name': roomFromQr ?? '',
        'rack_slot': (rackSlot != null && rackSlot.isNotEmpty) ? rackSlot : cabinetFromQr,
        'notes': 'Scanned via mobile app',
        'logged_by': loggedBy ?? currentUser,
        'logged_at': FieldValue.serverTimestamp(),
        'status': 'scanned',
        if (portsData != null && portsData.isNotEmpty) 'ports_data': portsData,
      });

      await _firestore.collection('equipment').doc(equipmentId).update({
        'quantity': quantity,
        'port_count': portCount,
        'ports_data': portsData ?? [],
        'updated_at': FieldValue.serverTimestamp(),
      });

      // Save Activity Log
      await _firestore.collection('activity_logs').add({
        'equipment_id': equipmentId,
        'unit_name': unitName,
        'manufacturer': manufacturer,
        'action_type': 'scanned',
        'performed_by': loggedBy ?? currentUser,
        'performed_at': FieldValue.serverTimestamp(),
        'details': 'Equipment scanned. Qty: $quantity, Ports: $portCount',
        'room': roomFromQr,
        'cabinet': (rackSlot != null && rackSlot.isNotEmpty) ? rackSlot : cabinetFromQr,
      });

      return {
        'success': true, 
        'message': 'Log added to Firestore.',
        'equipment': {
          'unit_name': unitName ?? 'Equipment',
          'manufacturer': manufacturer ?? '',
          'is_active': '1'
        },
        'logged': {
          'quantity': quantity,
          'port_count': portCount
        }
      };
    } catch (e) {
      return {'success': false, 'error': 'Failed to process scan: $e'};
    }
  }

  // ── Inventory Log ──────────────────────────────────────────

  static Future<List<InventoryLog>> getInventoryLog({
    String? dateFrom,
    String? dateTo,
    dynamic equipmentId,
    String? search,
    String? roomName,
    String? actionType,
  }) async {
    try {
      var query = _firestore.collection('inventory_logs').orderBy('logged_at', descending: true);
      if (equipmentId != null) query = query.where('equipment_id', isEqualTo: equipmentId.toString());
      if (roomName != null) query = query.where('room_name', isEqualTo: roomName);
      if (actionType != null) query = query.where('status', isEqualTo: actionType);
      
      final snap = await query.get();
      var logs = snap.docs.map((doc) => InventoryLog.fromMap(doc.id, doc.data() as Map<String, dynamic>)).toList();
      
      if (dateFrom != null || dateTo != null) {
        logs = logs.where((log) {
          if (log.loggedAt == null) return false;
          final dt = log.loggedAt!.toLocal();
          if (dateFrom != null) {
            final dFrom = DateTime.tryParse(dateFrom);
            if (dFrom != null && dt.isBefore(dFrom)) return false;
          }
          if (dateTo != null) {
            final dTo = DateTime.tryParse(dateTo);
            if (dTo != null && dt.isAfter(dTo.add(const Duration(days: 1)))) return false;
          }
          return true;
        }).toList();
      }
      
      if (search != null && search.isNotEmpty) {
        final s = search.toLowerCase();
        logs = logs.where((log) => 
          (log.unitName?.toLowerCase().contains(s) ?? false) || 
          (log.manufacturer?.toLowerCase().contains(s) ?? false)
        ).toList();
      }
      return logs;
    } catch (_) {
      return await _db.getInventoryLogs(
        dateFrom: dateFrom,
        dateTo: dateTo,
        equipmentId: equipmentId?.toString(),
        search: search,
        roomName: roomName,
      );
    }
  }

  // ── Activity Log ───────────────────────────────────────────

  static Future<List<ActivityLog>> getActivityLog({
    String? action,
    String? search,
    int limit = 50,
  }) async {
    try {
      var query = _firestore.collection('activity_logs').orderBy('performed_at', descending: true).limit(limit);
      if (action != null) query = query.where('action_type', isEqualTo: action);
      
      final snap = await query.get();
      var logs = snap.docs.map((doc) => ActivityLog.fromMap(doc.id, doc.data() as Map<String, dynamic>)).toList();
      
      if (search != null && search.isNotEmpty) {
        final s = search.toLowerCase();
        logs = logs.where((log) => 
          (log.unitName?.toLowerCase().contains(s) ?? false) || 
          (log.manufacturer?.toLowerCase().contains(s) ?? false) ||
          (log.performedBy?.toLowerCase().contains(s) ?? false)
        ).toList();
      }
      return logs;
    } catch (_) {
      return await _db.getActivityLogs(
        actionType: action,
        search: search,
        limit: limit,
      );
    }
  }

  static Future<Map<String, dynamic>> clearActivityLogs() async {
    try {
      final snapshot = await _firestore.collection('activity_logs').get();
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
      return {'success': true, 'message': 'Logs cleared.'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ── Rooms / Rack Map ───────────────────────────────────────

  static Future<List<Room>> getRooms() async {
    try {
      final snap = await _firestore.collection('rooms').where('is_active', isEqualTo: true).get();
      return snap.docs.map((doc) => Room.fromMap(doc.id, doc.data() as Map<String, dynamic>)).toList();
    } catch (_) {
      return await _db.getAllRooms();
    }
  }

  static Future<Map<String, dynamic>> addRoom({
    required String name,
    String? description,
  }) async {
    try {
      final docRef = await _firestore.collection('rooms').add({
        'name': name,
        'description': description ?? '',
        'is_active': true,
        'created_at': FieldValue.serverTimestamp(),
      });
      return {'success': true, 'data': {'id': docRef.id}};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteRoom({
    required dynamic roomId,
  }) async {
    try {
      final roomDoc = await _firestore.collection('rooms').doc(roomId.toString()).get();
      if (!roomDoc.exists) {
        return {'success': false, 'error': 'Room not found.'};
      }
      final roomData = roomDoc.data();
      final roomName = roomData != null ? roomData['name']?.toString() : null;

      // Cascade delete all cabinets (racks) inside this room
      final racksSnap = await _firestore.collection('racks')
          .where('room_id', isEqualTo: roomId.toString())
          .get();
          
      for (final doc in racksSnap.docs) {
        final data = doc.data();
        final rackId = data['rack_id']?.toString();
        if (rackId != null) {
          await deleteRack(roomId: roomId, rackId: rackId);
        }
      }

      await _db.deleteRoom(roomId.toString());
      await _firestore.collection('rooms').doc(roomId.toString()).delete();

      if (roomName != null) {
        final detailsJson = jsonEncode({'room_id': roomId.toString(), 'room_name': roomName});
        await _firestore.collection('activity_logs').add({
          'action_type': 'delete_room',
          'performed_by': currentUser,
          'performed_at': FieldValue.serverTimestamp(),
          'unit_name': 'Room Management',
          'details': detailsJson,
        });
      }

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> restoreRoom({
    required dynamic roomId,
    String? roomName,
  }) async {
    try {
      if (roomName == null) {
        return {'success': false, 'error': 'Cannot restore: Missing room name.'};
      }

      await _firestore.collection('rooms').doc(roomId.toString()).set({
        'name': roomName,
        'description': 'Restored from activity log',
        'is_active': true,
        'created_at': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('activity_logs').add({
        'action_type': 'restore_room',
        'performed_by': currentUser,
        'performed_at': FieldValue.serverTimestamp(),
        'unit_name': 'Room Management',
        'details': jsonEncode({'room_id': roomId.toString(), 'room_name': roomName}),
      });

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getRackMap([dynamic roomId]) async {
    try {
      final String? rId = roomId?.toString();
      
      // 1. Get all slots for the room (or all rooms if rId is null)
      Query slotQuery = _firestore.collection('rack_slots');
      if (rId != null) {
        slotQuery = slotQuery.where('room_id', isEqualTo: rId);
      }
      final slotSnap = await slotQuery.get();

      // 2. Get all equipment to perform a client-side join.
      final equipmentSnap = await _firestore.collection('equipment').get();
      final equipmentMap = <String, Equipment>{};
      final equipmentDataMap = <String, Map<String, dynamic>>{};
      for (final doc in equipmentSnap.docs) {
        final data = doc.data() as Map<String, dynamic>;
        equipmentDataMap[doc.id] = data;
        equipmentMap[doc.id] = Equipment.fromMap(doc.id, data);
      }

      // 3. Iterate through slots and enrich them with fresh equipment data.
      final List<Map<String, dynamic>> slots = slotSnap.docs.map((doc) {
        final slotData = doc.data() as Map<String, dynamic>?;
        final equipmentId = slotData?['equipment_id']?.toString();
        final equipment = equipmentId != null ? equipmentMap[equipmentId] : null;
        final rawEqData = equipmentId != null ? equipmentDataMap[equipmentId] : null;
        return <String, dynamic>{
          'id': doc.id,
          if (slotData != null) ...slotData,
          'equipment_name': equipment?.unitName,
          'manufacturer': equipment?.manufacturer,
          'status': equipment?.isActive == true ? 'active' : 'inactive',
          'quantity': rawEqData?['quantity'] ?? 0,
          'port_count': rawEqData?['port_count'] ?? 0,
          'ports_data': rawEqData?['ports_data'] ?? [],
        };
      }).toList();

      // Fetch registered empty racks
      Query rackQuery = _firestore.collection('racks');
      if (rId != null) {
        rackQuery = rackQuery.where('room_id', isEqualTo: rId);
      }
      final rackSnap = await rackQuery.get();
          
      for (final doc in rackSnap.docs) {
        final data = doc.data() as Map<String, dynamic>?;
        final rackId = data?['rack_id'];
        final rackRoomId = data?['room_id'];
        // Ensure empty racks appear by injecting a dummy empty slot
        if (!slots.any((s) => s['rack_id'] == rackId && s['room_id'] == rackRoomId)) {
          slots.add({
            'id': doc.id,
            'rack_id': rackId,
            'slot_number': data?['slots'] ?? 42,
            'room_id': rackRoomId ?? rId,
          });
        }
      }

      return {'success': true, 'data': slots};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<List<Equipment>> getUnassignedEquipment({String? roomName, String? cabinetName}) async {
    try {
      final snapshot = await _firestore.collection('equipment')
          .where('is_active', isEqualTo: true)
          .get();
          
      final slotsSnap = await _firestore.collection('rack_slots').get();
      final assignedIds = slotsSnap.docs.map((d) => d.data()['equipment_id']?.toString() ?? '').toSet();

      final unassigned = snapshot.docs.where((doc) {
        if (assignedIds.contains(doc.id)) return false;

        final data = doc.data();
        final eqRoom = data?['room']?.toString() ?? '';
        final eqCab = data?['cabinet']?.toString() ?? '';
        
        if (roomName != null && cabinetName != null) {
          return eqRoom == roomName && eqCab == cabinetName;
        }
        return eqCab.trim().isEmpty;
      }).map((doc) => Equipment.fromMap(doc.id, doc.data() as Map<String, dynamic>)).toList();
      
      return unassigned;
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> assignSlot({
    required dynamic roomId,
    required String rackId,
    required int slotNumber,
    required dynamic equipmentId,
    bool isAutoAssign = false,
  }) async {
    try {
      if (!isAutoAssign) {
        final eq = await getEquipmentById(equipmentId);
        if (eq != null) {
          final roomDoc = await _firestore.collection('rooms').doc(roomId.toString()).get();
          final roomData = roomDoc.data();
          final roomName = (roomDoc.exists && roomData != null) ? (roomData['name'] ?? eq.room) : eq.room;

          await _firestore.collection('equipment').doc(equipmentId.toString()).update({
            'room': roomName,
            'cabinet': rackId,
            'updated_at': FieldValue.serverTimestamp(),
          });

          await _firestore.collection('activity_logs').add({
            'equipment_id': equipmentId.toString(),
            'unit_name': eq.unitName,
            'manufacturer': eq.manufacturer,
            'action_type': 'assigned',
            'performed_by': currentUser,
            'performed_at': FieldValue.serverTimestamp(),
            'room': roomName,
            'cabinet': rackId,
          });

          await _firestore.collection('inventory_logs').add({
            'equipment_id': equipmentId.toString(),
            'unit_name': eq.unitName,
            'manufacturer': eq.manufacturer,
            'quantity': 0,
            'port_count': 0,
            'room_name': roomName,
            'rack_slot': rackId,
            'notes': 'Assigned to slot $slotNumber',
            'logged_by': currentUser,
            'logged_at': FieldValue.serverTimestamp(),
            'status': 'assigned',
          });
        }
      }

      await _firestore.collection('rack_slots').add({
        'room_id': roomId.toString(),
        'rack_id': rackId,
        'slot_number': slotNumber,
        'equipment_id': equipmentId.toString(),
        'assigned_at': FieldValue.serverTimestamp(),
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> unassignSlot({
    required dynamic roomId,
    required String rackId,
    required int slotNumber,
  }) async {
    try {
      final snapshot = await _firestore.collection('rack_slots')
          .where('room_id', isEqualTo: roomId.toString())
          .where('rack_id', isEqualTo: rackId)
          .where('slot_number', isEqualTo: slotNumber)
          .get();
          
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final eqId = data?['equipment_id'];
        if (eqId != null) {
          final eq = await getEquipmentById(eqId);
          if (eq != null) {
            await _firestore.collection('equipment').doc(eqId.toString()).update({
              'cabinet': '',
              'updated_at': FieldValue.serverTimestamp(),
            });
            await _firestore.collection('activity_logs').add({
              'equipment_id': eqId.toString(),
              'unit_name': eq.unitName,
              'manufacturer': eq.manufacturer,
              'action_type': 'unassigned',
              'performed_by': currentUser,
              'performed_at': FieldValue.serverTimestamp(),
              'room': eq.room,
              'cabinet': rackId,
            });
            await _firestore.collection('inventory_logs').add({
              'equipment_id': eqId.toString(),
              'unit_name': eq.unitName,
              'manufacturer': eq.manufacturer,
              'quantity': 0,
              'port_count': 0,
              'room_name': eq.room,
              'rack_slot': '',
              'notes': 'Unassigned from slot $slotNumber',
              'logged_by': currentUser,
              'logged_at': FieldValue.serverTimestamp(),
              'status': 'unassigned',
            });
          }
        }
        await doc.reference.delete();
      }
      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> addRack({
    required dynamic roomId,
    required String rackId,
    int slots = 42,
  }) async {
    try {
      await _firestore.collection('racks').add({
        'room_id': roomId.toString(),
        'rack_id': rackId,
        'slots': slots,
        'created_at': FieldValue.serverTimestamp(),
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deleteRack({
    required dynamic roomId,
    required String rackId,
  }) async {
    try {
      // Unassign all equipment from the slots in this rack first
      final slotSnapshot = await _firestore.collection('rack_slots')
          .where('room_id', isEqualTo: roomId.toString())
          .where('rack_id', isEqualTo: rackId)
          .get();
      
      for (final doc in slotSnapshot.docs) {
        final slotData = doc.data();
        if (slotData?['equipment_id'] != null) {
          final slotNum = int.tryParse(slotData?['slot_number']?.toString() ?? '0') ?? 0;
          await unassignSlot(roomId: roomId, rackId: rackId, slotNumber: slotNum);
        }
      }

      // Now, delete the rack document itself
      final rackSnapshot = await _firestore.collection('racks')
          .where('room_id', isEqualTo: roomId.toString())
          .where('rack_id', isEqualTo: rackId)
          .get();
          
      for (final doc in rackSnapshot.docs) {
        await doc.reference.delete();
      }

      // Log the rack deletion
      final roomDoc = await _firestore.collection('rooms').doc(roomId.toString()).get();
      final roomData = roomDoc.data();
      final roomName = (roomDoc.exists && roomData != null) ? roomData['name']?.toString() ?? 'Unknown Room' : 'Unknown Room';
      await _firestore.collection('activity_logs').add({'action_type': 'delete_rack', 'performed_by': currentUser, 'performed_at': FieldValue.serverTimestamp(), 'unit_name': 'Cabinet Management', 'room': roomName, 'cabinet': rackId});

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> renameRack({
    required dynamic roomId,
    required String oldRackId,
    required String newRackId,
  }) async {
    try {
      // Update Racks
      final snapshot = await _firestore.collection('racks')
          .where('room_id', isEqualTo: roomId.toString())
          .where('rack_id', isEqualTo: oldRackId)
          .get();
          
      for (final doc in snapshot.docs) {
        await doc.reference.update({'rack_id': newRackId});
      }
      
      // Update Slots
      final slotSnapshot = await _firestore.collection('rack_slots')
          .where('room_id', isEqualTo: roomId.toString())
          .where('rack_id', isEqualTo: oldRackId)
          .get();
          
      for (final doc in slotSnapshot.docs) {
        await doc.reference.update({'rack_id': newRackId});
      }
      
      // Update all equipment within the renamed rack to point to the new cabinet ID
      final roomDoc = await _firestore.collection('rooms').doc(roomId.toString()).get();
      final roomData = roomDoc.data();
      final roomName = (roomDoc.exists && roomData != null) ? roomData['name']?.toString() : null;

      if (roomName != null) {
        final equipmentInRackSnap = await _firestore.collection('equipment')
            .where('room', isEqualTo: roomName)
            .where('cabinet', isEqualTo: oldRackId)
            .get();
        
        for (final doc in equipmentInRackSnap.docs) {
          await doc.reference.update({'cabinet': newRackId});
        }
      }

      // Log the activity for the audit trail and to enable 'undo' functionality
      final detailsJson = jsonEncode({
        'old_rack_id': oldRackId,
        'new_rack_id': newRackId,
      });
      await _firestore.collection('activity_logs').add({
        'action_type': 'rename_rack',
        'performed_by': currentUser,
        'performed_at': FieldValue.serverTimestamp(),
        'unit_name': 'Cabinet Management',
        'room': roomName,
        'cabinet': newRackId,
        'details': detailsJson,
      });

      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ── User Management ────────────────────────────────────────

  static Future<Map<String, dynamic>> createUser({
    required String username,
    required String password,
  }) async {
    try {
      // Check if username already exists
      final existingUser = await _usersCollection.where('username', isEqualTo: username).limit(1).get();
      if (existingUser.docs.isNotEmpty) {
        return {'success': false, 'error': 'Username already exists.'};
      }

      await _usersCollection.add({
        'username': username,
        'password': password, // WARNING: Storing plain text passwords is a major security risk. Use Firebase Auth.
        'status': 'pending', // 'pending', 'approved', 'denied'
        'is_admin': false,
        'created_at': FieldValue.serverTimestamp(),
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>?> getUserForLogin(String username) async {
    try {
      final snapshot = await _usersCollection.where('username', isEqualTo: username).limit(1).get();
      if (snapshot.docs.isEmpty) {
        return null;
      }
      final userDoc = snapshot.docs.first;
      return {
        'id': userDoc.id,
        ...userDoc.data() as Map<String, dynamic>,
      };
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>> changePassword(String username, String oldPassword, String newPassword) async {
    try {
      final snapshot = await _usersCollection.where('username', isEqualTo: username).limit(1).get();
      if (snapshot.docs.isEmpty) {
        return {'success': false, 'error': 'User not found in database (hardcoded account).'};
      }
      
      final userDoc = snapshot.docs.first;
      if ((userDoc.data() as Map<String, dynamic>?)?['password'] != oldPassword) {
        return {'success': false, 'error': 'Incorrect old password.'};
      }
      
      final docId = userDoc.id;
      await _usersCollection.doc(docId).update({'password': newPassword});
      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  static Future<List<Map<String, dynamic>>> getPendingUsers() async {
    try {
      final snapshot = await _usersCollection.where('status', isEqualTo: 'pending').get();
      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>}).toList();
    } catch (e) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getApprovedUsers() async {
    try {
      final snapshot = await _usersCollection.where('status', isEqualTo: 'approved').get();
      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>}).toList();
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> updateUserStatus(String userId, String status) async {
    try {
      await _usersCollection.doc(userId).update({'status': status});
      return {'success': true};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ── Auto-create missing Rooms and Racks ────────────────────

  static Future<void> _ensureRoomAndRackExist(String roomName, String cabinetName) async {
    if (roomName.trim().isEmpty || cabinetName.trim().isEmpty) return;

    try {
      final roomSnap = await _firestore.collection('rooms').where('name', isEqualTo: roomName.trim()).limit(1).get();
      String roomId;

      if (roomSnap.docs.isEmpty) {
        final newRoomRef = await _firestore.collection('rooms').add({
          'name': roomName.trim(),
          'floor': 'Auto-generated',
          'description': 'Auto-created during equipment assignment',
          'is_active': true,
          'created_at': FieldValue.serverTimestamp(),
        });
        roomId = newRoomRef.id;

        await _firestore.collection('activity_logs').add({
          'action_type': 'add_room',
          'performed_by': currentUser,
          'performed_at': FieldValue.serverTimestamp(),
          'unit_name': 'Room Management',
          'details': jsonEncode({'room_id': roomId, 'room_name': roomName.trim()}),
        });
      } else {
        roomId = roomSnap.docs.first.id;
      }

      final rackSnap = await _firestore.collection('racks')
          .where('room_id', isEqualTo: roomId)
          .where('rack_id', isEqualTo: cabinetName.trim())
          .limit(1).get();

      if (rackSnap.docs.isEmpty) {
        await _firestore.collection('racks').add({
          'room_id': roomId,
          'rack_id': cabinetName.trim(),
          'slots': 42,
          'created_at': FieldValue.serverTimestamp(),
        });

        await _firestore.collection('activity_logs').add({
          'action_type': 'add_rack',
          'performed_by': currentUser,
          'performed_at': FieldValue.serverTimestamp(),
          'unit_name': 'Cabinet Management',
          'room': roomName.trim(),
          'cabinet': cabinetName.trim(),
        });
      }
    } catch (e) {
      // Fail silently to avoid blocking the main transaction
    }
  }

  static Future<void> _autoAssignEquipmentToRack(String equipmentId, String roomName, String cabinetName) async {
    if (roomName.trim().isEmpty || cabinetName.trim().isEmpty) return;

    try {
      final roomSnap = await _firestore.collection('rooms').where('name', isEqualTo: roomName.trim()).limit(1).get();
      if (roomSnap.docs.isEmpty) return;
      final roomId = roomSnap.docs.first.id;

      final rackSnap = await _firestore.collection('racks')
          .where('room_id', isEqualTo: roomId)
          .where('rack_id', isEqualTo: cabinetName.trim())
          .limit(1).get();

      if (rackSnap.docs.isEmpty) return;

      final rackData = rackSnap.docs.first.data() as Map<String, dynamic>?;
      final int maxSlots = (rackData?['slots'] as num?)?.toInt() ?? 42;

      final slotSnap = await _firestore.collection('rack_slots')
          .where('room_id', isEqualTo: roomId)
          .where('rack_id', isEqualTo: cabinetName.trim())
          .get();

      final occupiedSlots = slotSnap.docs.map((d) => ((d.data() as Map<String, dynamic>?)?['slot_number'] as num?)?.toInt() ?? 0).toSet();

      int? availableSlot;
      for (int i = 1; i <= maxSlots; i++) {
        if (!occupiedSlots.contains(i)) {
          availableSlot = i;
          break;
        }
      }

      if (availableSlot != null) {
        await assignSlot(roomId: roomId, rackId: cabinetName.trim(), slotNumber: availableSlot, equipmentId: equipmentId, isAutoAssign: true);
      }
    } catch (e) {
      // Fail silently to avoid blocking the main transaction
    }
  }
}
