import 'package:cloud_firestore/cloud_firestore.dart';

class Equipment {
  final String? id; // Firestore Document ID
  final String unitName;
  final String manufacturer;
  final String? description;
  final String room;
  final String cabinet;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Equipment({
    this.id,
    required this.unitName,
    required this.manufacturer,
    this.description,
    required this.room,
    required this.cabinet,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory Equipment.fromMap(String id, Map<String, dynamic> map) {
    return Equipment(
      id: id,
      unitName: map['unit_name']?.toString() ?? '',
      manufacturer: map['manufacturer']?.toString() ?? '',
      description: map['description']?.toString(),
      room: map['room']?.toString() ?? '',
      cabinet: map['cabinet']?.toString() ?? '',
      isActive: map['is_active'] == true || map['is_active'] == '1',
      createdAt: (map['created_at'] as Timestamp?)?.toDate(),
      updatedAt: (map['updated_at'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'unit_name': unitName,
      'manufacturer': manufacturer,
      'description': description,
      'room': room,
      'cabinet': cabinet,
      'is_active': isActive,
      'created_at': createdAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(createdAt!),
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}

class Room {
  final String? id; // Firestore Document ID
  final String name;
  final String floor;
  final String? description;
  final int slotCount;
  final int occupiedSlots;
  final bool isActive;

  Room({
    this.id,
    required this.name,
    required this.floor,
    this.description,
    this.slotCount = 0,
    this.occupiedSlots = 0,
    this.isActive = true,
  });

  factory Room.fromMap(String id, Map<String, dynamic> map) {
    return Room(
      id: id,
      name: map['name']?.toString() ?? '',
      floor: map['floor']?.toString() ?? '',
      description: map['description']?.toString(),
      slotCount: int.tryParse(map['slot_count']?.toString() ?? '0') ?? 0,
      occupiedSlots: int.tryParse(map['occupied_slots']?.toString() ?? '0') ?? 0,
      isActive: map['is_active'] == true || map['is_active'] == '1',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'floor': floor,
      'description': description,
      'slot_count': slotCount,
      'occupied_slots': occupiedSlots,
      'is_active': isActive,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Room && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class ActivityLog {
  final String? id;
  final String? equipmentId; // Changed to String for Firestore reference
  final String? unitName;
  final String? manufacturer;
  final String actionType;
  final String? room;
  final String? cabinet;
  final DateTime? performedAt;
  final String? performedBy;
  final String? details;

  ActivityLog({
    this.id,
    this.equipmentId,
    this.unitName,
    this.manufacturer,
    required this.actionType,
    this.room,
    this.cabinet,
    this.performedAt,
    this.performedBy,
    this.details,
  });

  factory ActivityLog.fromMap(String id, Map<String, dynamic> map) {
    return ActivityLog(
      id: id,
      equipmentId: map['equipment_id']?.toString(),
      unitName: map['unit_name']?.toString(),
      manufacturer: map['manufacturer']?.toString(),
      actionType: map['action_type']?.toString() ?? '',
      room: map['room']?.toString(),
      cabinet: map['cabinet']?.toString(),
      performedAt: (map['performed_at'] as Timestamp?)?.toDate(),
      performedBy: map['performed_by']?.toString(),
      details: map['details']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'equipment_id': equipmentId,
      'unit_name': unitName,
      'manufacturer': manufacturer,
      'action_type': actionType,
      'room': room,
      'cabinet': cabinet,
      'performed_at': performedAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(performedAt!),
      'performed_by': performedBy,
      'details': details,
    };
  }
}

class InventoryLog {
  final String? id;
  final String? equipmentId;
  final String? unitName;
  final String? manufacturer;
  final int quantity;
  final String? roomId;
  final String? roomName;
  final String? rackSlot;
  final DateTime? loggedAt;
  final String? loggedBy;
  final int portCount;
  final String? notes;
  final String? status;

  InventoryLog({
    this.id,
    this.equipmentId,
    this.unitName,
    this.manufacturer,
    required this.quantity,
    this.roomId,
    this.roomName,
    this.rackSlot,
    this.loggedAt,
    this.loggedBy,
    required this.portCount,
    this.notes,
    this.status,
  });

  factory InventoryLog.fromMap(String id, Map<String, dynamic> map) {
    return InventoryLog(
      id: id,
      equipmentId: map['equipment_id']?.toString(),
      unitName: map['unit_name']?.toString(),
      manufacturer: map['manufacturer']?.toString(),
      quantity: int.tryParse(map['quantity']?.toString() ?? '0') ?? 0,
      roomId: map['room_id']?.toString(),
      roomName: map['room_name']?.toString(),
      rackSlot: map['rack_slot']?.toString(),
      loggedAt: (map['logged_at'] as Timestamp?)?.toDate(),
      loggedBy: map['logged_by']?.toString(),
      portCount: int.tryParse(map['port_count']?.toString() ?? '0') ?? 0,
      notes: map['notes']?.toString(),
      status: map['status']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'equipment_id': equipmentId,
      'unit_name': unitName,
      'manufacturer': manufacturer,
      'quantity': quantity,
      'room_id': roomId,
      'room_name': roomName,
      'rack_slot': rackSlot,
      'logged_at': loggedAt == null ? FieldValue.serverTimestamp() : Timestamp.fromDate(loggedAt!),
      'logged_by': loggedBy,
      'port_count': portCount,
      'notes': notes,
      'status': status,
    };
  }
}

class RackSlot {
  final String? id;
  final String rackId;
  final int slotNumber;
  final String? equipmentId;
  final String? equipmentName;
  final String? manufacturer;
  final String? status;
  final String? portType;
  final String? qrCode;
  final String? assignedAt;

  const RackSlot({
    this.id,
    required this.rackId,
    required this.slotNumber,
    this.equipmentId,
    this.equipmentName,
    this.manufacturer,
    this.status,
    this.portType,
    this.qrCode,
    this.assignedAt,
  });

  factory RackSlot.fromMap(String id, Map<String, dynamic> map) {
    return RackSlot(
      id: id,
      rackId: map['rack_id'] ?? '',
      slotNumber: int.tryParse(map['slot_number']?.toString() ?? '0') ?? 0,
      equipmentId: map['equipment_id']?.toString(),
      equipmentName: map['equipment_name']?.toString(),
      manufacturer: map['manufacturer']?.toString(),
      status: map['status']?.toString(),
      portType: map['port_type']?.toString(),
      qrCode: map['qr_code']?.toString(),
      assignedAt: map['assigned_at']?.toString(),
    );
  }

  bool get isOccupied => equipmentId != null;
  bool get isActive   => status == 'active' || status == null;
}