class Equipment {
  final int id;
  final String unitName;
  final String brand;
  final String? description;
  final String room;
  final String cabinet;
  final bool isActive;
  final String? createdAt;
  final String? qrData;

  const Equipment({
    required this.id,
    required this.unitName,
    required this.brand,
    this.description,
    required this.room,
    required this.cabinet,
    required this.isActive,
    this.createdAt,
    this.qrData,
  });

  factory Equipment.fromJson(Map<String, dynamic> j) => Equipment(
        id:          int.parse(j['id'].toString()),
        unitName:    j['unit_name'] ?? '',
        brand:       j['brand'] ?? '',
        description: j['description'],
        room:        j['room'] ?? '',
        cabinet:     j['cabinet'] ?? '',
        isActive:    j['is_active'].toString() == '1' || j['is_active'] == true,
        createdAt:   j['created_at'],
        qrData:      j['qr_data'],
      );
}
