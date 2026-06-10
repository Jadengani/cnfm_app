import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_models.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // =====================
  // EQUIPMENT COLLECTION
  // =====================

  // Create new equipment
  Future<void> addEquipment(Equipment equipment) async {
    final data = equipment.toMap();
    data['created_at'] ??= FieldValue.serverTimestamp();
    data['updated_at'] ??= FieldValue.serverTimestamp();
    await _db.collection('equipment').add(data);
  }

  // Read stream of all active equipment
  Stream<List<Equipment>> streamEquipment() {
    return _db
        .collection('equipment')
        .where('is_active', isEqualTo: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Equipment.fromMap(doc.id, doc.data()))
            .toList());
  }

  // Get all equipment once (Future-based instead of Stream)
  Future<List<Equipment>> getAllEquipment({String? search, bool? active}) async {
    Query<Map<String, dynamic>> query = _db.collection('equipment');
    
    if (active != null) {
      query = query.where('is_active', isEqualTo: active);
    }
    final snapshot = await query.get();
    var results = snapshot.docs.map((doc) => Equipment.fromMap(doc.id, doc.data())).toList();

    // Client-side search (Firestore doesn't natively support LIKE '%search%')
    if (search != null && search.isNotEmpty) {
      final s = search.toLowerCase();
      results = results.where((eq) =>
          (eq.unitName.toLowerCase().contains(s)) ||
          (eq.manufacturer.toLowerCase().contains(s)) ||
          (eq.description?.toLowerCase().contains(s) ?? false)).toList();
    }
    return results;
  }

  // Get equipment by exact ID
  Future<Equipment?> getEquipmentById(String id) async {
    final doc = await _db.collection('equipment').doc(id).get();
    if (doc.exists && doc.data() != null) {
      return Equipment.fromMap(doc.id, doc.data()!);
    }
    return null;
  }

  // Get equipment by details (Exact Match)
  Future<Equipment?> getEquipmentByDetails({
    required String unitName,
    required String manufacturer,
    required String room,
    required String cabinet,
  }) async {
    final snapshot = await _db.collection('equipment')
        .where('unit_name', isEqualTo: unitName)
        .where('manufacturer', isEqualTo: manufacturer)
        .where('room', isEqualTo: room)
        .where('cabinet', isEqualTo: cabinet)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      return Equipment.fromMap(snapshot.docs.first.id, snapshot.docs.first.data());
    }
    return null;
  }

  // Get equipment by unit name
  Future<Equipment?> getEquipmentByUnitName(String unitName) async {
    final snapshot = await _db.collection('equipment')
        .where('unit_name', isEqualTo: unitName)
        .limit(1)
        .get();
        
    if (snapshot.docs.isNotEmpty) {
      return Equipment.fromMap(snapshot.docs.first.id, snapshot.docs.first.data());
    }
    return null;
  }

  // Update existing equipment
  Future<void> updateEquipment(Equipment equipment) async {
    if (equipment.id != null) {
      final data = equipment.toMap();
      data['updated_at'] = FieldValue.serverTimestamp();
      await _db.collection('equipment').doc(equipment.id).update(data);
    }
  }

  // "Soft Delete" equipment (set isActive to false)
  Future<void> deleteEquipment(String equipmentId) async {
    await _db.collection('equipment').doc(equipmentId).update({
      'is_active': false,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  // Delete equipment completely (Hard Delete)
  Future<void> deleteEquipmentById(String id) async {
    await _db.collection('equipment').doc(id).delete();
  }

  Future<void> deleteEquipmentByDetails({
    required String unitName,
    required String manufacturer,
    required String room,
    required String cabinet,
  }) async {
    final snapshot = await _db.collection('equipment')
        .where('unit_name', isEqualTo: unitName)
        .where('manufacturer', isEqualTo: manufacturer)
        .where('room', isEqualTo: room)
        .where('cabinet', isEqualTo: cabinet)
        .get();
    for (var doc in snapshot.docs) {
      await doc.reference.delete();
    }
  }

  // =====================
  // ROOM COLLECTION
  // =====================

  Future<void> addRoom(Room room) async {
    await _db.collection('rooms').add(room.toMap());
  }

  Stream<List<Room>> streamRooms() {
    return _db.collection('rooms').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => Room.fromMap(doc.id, doc.data())).toList());
  }

  // Replaces getAllRooms non-stream
  Future<List<Room>> getAllRooms({bool? active}) async {
    Query<Map<String, dynamic>> query = _db.collection('rooms');
    if (active != null) {
      query = query.where('is_active', isEqualTo: active);
    }
    final snapshot = await query.get();
    return snapshot.docs.map((doc) => Room.fromMap(doc.id, doc.data())).toList();
  }

  Future<void> setRoomActiveStatus(String roomId, bool isActive) async {
    await _db.collection('rooms').doc(roomId).update({'is_active': isActive});
  }

  Future<void> deleteRoom(String roomId) async {
    await _db.collection('rooms').doc(roomId).delete();
  }

  // =====================
  // ACTIVITY LOGS
  // =====================
  
  Future<void> addActivityLog(ActivityLog log) async {
    final data = log.toMap();
    data['performed_at'] ??= FieldValue.serverTimestamp();
    data['performed_by'] ??= data['performed_by'] ?? 'mobile';
    await _db.collection('activity_logs').add(data);
  }

  // Replaces getActivityLog and getFilteredActivityLogs
  Future<List<ActivityLog>> getActivityLogs({
    String? dateFrom,
    String? dateTo,
    String? search,
    String? roomName,
    String? actionType,
    int? limit,
  }) async {
    var query = _db.collection('activity_logs').orderBy('performed_at', descending: true);

    if (roomName != null && roomName.isNotEmpty) {
      query = query.where('room', isEqualTo: roomName);
    }
    if (actionType != null && actionType.isNotEmpty) {
      query = query.where('action_type', isEqualTo: actionType);
    }
    if (limit != null) {
      query = query.limit(limit);
    }

    final snapshot = await query.get();
    var results = snapshot.docs.map((doc) => ActivityLog.fromMap(doc.id, doc.data())).toList();

    // Client-side Date & Search Filters
    if (dateFrom != null || dateTo != null || (search != null && search.isNotEmpty)) {
      final s = search?.toLowerCase();
      final from = dateFrom != null ? DateTime.tryParse(dateFrom) : null;
      final to = dateTo != null ? DateTime.tryParse(dateTo) : null;

      results = results.where((log) {
        bool matchesDate = true;
        if (from != null && log.performedAt != null) {
          matchesDate = log.performedAt!.isAfter(from.subtract(const Duration(seconds: 1)));
        }
        if (to != null && log.performedAt != null) {
          final nextDay = DateTime(to.year, to.month, to.day + 1);
          matchesDate = matchesDate && log.performedAt!.isBefore(nextDay);
        }
        bool matchesSearch = true;
        if (s != null && s.isNotEmpty) {
          matchesSearch = (log.unitName?.toLowerCase().contains(s) ?? false) ||
                          (log.manufacturer?.toLowerCase().contains(s) ?? false);
        }
        return matchesDate && matchesSearch;
      }).toList();
    }
    return results;
  }

  // =====================
  // INVENTORY LOGS
  // =====================

  Future<void> addInventoryLog(InventoryLog log) async {
    final data = log.toMap();
    data['logged_at'] ??= FieldValue.serverTimestamp();
    data['logged_by'] ??= data['logged_by'] ?? 'mobile';
    await _db.collection('inventory_logs').add(data);
  }

  // Replaces getInventoryLog
  Future<List<InventoryLog>> getInventoryLogs({
    String? dateFrom,
    String? dateTo,
    String? equipmentId,
    String? search,
    String? roomName,
  }) async {
    var query = _db.collection('inventory_logs').orderBy('logged_at', descending: true);

    if (equipmentId != null) {
      query = query.where('equipment_id', isEqualTo: equipmentId);
    }
    
    if (roomName != null && roomName.isNotEmpty) {
      query = query.where('room_name', isEqualTo: roomName);
    }

    final snapshot = await query.get();
    var results = snapshot.docs.map((doc) => InventoryLog.fromMap(doc.id, doc.data())).toList();

    // Client-side Date & Search Filters
    if (dateFrom != null || dateTo != null || (search != null && search.isNotEmpty)) {
      final s = search?.toLowerCase();
      final from = dateFrom != null ? DateTime.tryParse(dateFrom) : null;
      final to = dateTo != null ? DateTime.tryParse(dateTo) : null;

      results = results.where((log) {
        bool matchesDate = true;
        if (from != null && log.loggedAt != null) {
          matchesDate = log.loggedAt!.isAfter(from.subtract(const Duration(seconds: 1)));
        }
        if (to != null && log.loggedAt != null) {
          final nextDay = DateTime(to.year, to.month, to.day + 1);
          matchesDate = matchesDate && log.loggedAt!.isBefore(nextDay);
        }
        bool matchesSearch = true;
        if (s != null && s.isNotEmpty) {
          matchesSearch = (log.unitName?.toLowerCase().contains(s) ?? false) ||
                          (log.manufacturer?.toLowerCase().contains(s) ?? false);
        }
        return matchesDate && matchesSearch;
      }).toList();
    }
    return results;
  }

  // =====================
  // DANGER ZONE
  // =====================
  Future<void> clearAllData() async {
    final collections = ['equipment', 'rooms', 'activity_logs', 'inventory_logs'];
    for (final collection in collections) {
      final snapshot = await _db.collection(collection).get();
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
    }
  }
}