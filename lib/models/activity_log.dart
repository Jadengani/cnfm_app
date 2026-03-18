class ActivityLog {
  final int id;
  final int? equipmentId;
  final String? unitName;
  final String? brand;
  final String actionType;
  final String performedAt;
  final String? performedBy;
  final String? room;
  final String? cabinet;
  final String? details;
  final dynamic oldValue;
  final dynamic newValue;

  const ActivityLog({
    required this.id,
    this.equipmentId,
    this.unitName,
    this.brand,
    required this.actionType,
    required this.performedAt,
    this.performedBy,
    this.room,
    this.cabinet,
    this.details,
    this.oldValue,
    this.newValue,
  });

  factory ActivityLog.fromJson(Map<String, dynamic> j) => ActivityLog(
        id:          int.parse(j['id'].toString()),
        equipmentId: j['equipment_id'] != null ? int.tryParse(j['equipment_id'].toString()) : null,
        unitName:    j['unit_name'],
        brand:       j['brand'],
        actionType:  j['action_type'] ?? '',
        performedAt: j['performed_at'] ?? '',
        performedBy: j['performed_by'],
        room:        j['room'],
        cabinet:     j['cabinet'],
        details:     j['details'],
        oldValue:    j['old_value'],
        newValue:    j['new_value'],
      );
}
