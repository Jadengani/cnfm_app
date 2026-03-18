class Room {
  final int id;
  final String name;
  final String floor;
  final String? description;
  final int slotCount;
  final int occupiedSlots;

  const Room({
    required this.id,
    required this.name,
    required this.floor,
    this.description,
    required this.slotCount,
    required this.occupiedSlots,
  });

  factory Room.fromJson(Map<String, dynamic> j) => Room(
        id:            int.parse(j['id'].toString()),
        name:          j['name'] ?? '',
        floor:         j['floor'] ?? '',
        description:   j['description'],
        slotCount:     int.tryParse(j['slot_count'].toString()) ?? 0,
        occupiedSlots: int.tryParse(j['occupied_slots'].toString()) ?? 0,
      );
}

class RackSlot {
  final int id;
  final String rackId;
  final int slotNumber;
  final int? equipmentId;
  final String? equipmentName;
  final String? brand;
  final String? status;
  final String? portType;
  final String? qrCode;
  final String? assignedAt;

  const RackSlot({
    required this.id,
    required this.rackId,
    required this.slotNumber,
    this.equipmentId,
    this.equipmentName,
    this.brand,
    this.status,
    this.portType,
    this.qrCode,
    this.assignedAt,
  });

  factory RackSlot.fromJson(Map<String, dynamic> j) => RackSlot(
        id:            int.parse(j['id'].toString()),
        rackId:        j['rack_id'] ?? '',
        slotNumber:    int.tryParse(j['slot_number'].toString()) ?? 0,
        equipmentId:   j['equipment_id'] != null ? int.tryParse(j['equipment_id'].toString()) : null,
        equipmentName: j['equipment_name'],
        brand:         j['brand'],
        status:        j['status'],
        portType:      j['port_type'],
        qrCode:        j['qr_code'],
        assignedAt:    j['assigned_at'],
      );

  bool get isOccupied => equipmentId != null;
  bool get isActive   => status == 'active';
}
