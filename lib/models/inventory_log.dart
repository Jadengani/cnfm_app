class InventoryLog {
  final int id;
  final int? equipmentId;
  final String unitName;
  final String brand;
  final String? portTypeName;
  final int quantity;
  final int portCount;
  final int? roomId;
  final String? roomName;
  final String? rackSlot;
  final String loggedAt;
  final String? loggedBy;
  final String status;

  const InventoryLog({
    required this.id,
    this.equipmentId,
    required this.unitName,
    required this.brand,
    this.portTypeName,
    required this.quantity,
    required this.portCount,
    this.roomId,
    this.roomName,
    this.rackSlot,
    required this.loggedAt,
    this.loggedBy,
    required this.status,
  });

  factory InventoryLog.fromJson(Map<String, dynamic> j) => InventoryLog(
        id:           int.parse(j['log_id'].toString()),
        equipmentId:  j['equipment_id'] != null ? int.tryParse(j['equipment_id'].toString()) : null,
        unitName:     j['unit_name'] ?? '',
        brand:        j['brand'] ?? '',
        portTypeName: j['port_type_name'],
        quantity:     int.tryParse(j['quantity'].toString()) ?? 0,
        portCount:    int.tryParse(j['port_count'].toString()) ?? 0,
        roomId:       j['room_id'] != null ? int.tryParse(j['room_id'].toString()) : null,
        roomName:     j['room_name'],
        rackSlot:     j['rack_slot'],
        loggedAt:     j['logged_at'] ?? '',
        loggedBy:     j['logged_by'],
        status:       j['status'] ?? 'active',
      );
}
