import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/constants.dart';
import '../services/api_service.dart';
import '../models/app_models.dart';

class EquipmentDetailsScreen extends StatefulWidget {
  final dynamic equipmentId;

  const EquipmentDetailsScreen({super.key, required this.equipmentId});

  @override
  State<EquipmentDetailsScreen> createState() => _EquipmentDetailsScreenState();
}

class _EquipmentDetailsScreenState extends State<EquipmentDetailsScreen> {
  // --- STATE VARIABLES ---
  // Holds the fetched data and UI loading status
  Equipment? _equipment;
  bool _isLoading = true;
  String? _error;
  int _portCount = 0;
  int _quantity = 0;
  List<Map<String, dynamic>> _portsData = [];

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  // --- DATA FETCHING ---
  // Gathers data from two sources:
  // 1. ApiService (MySQL/Django backend) for the core equipment details (Brand, Room, etc.)
  // 2. Firestore (inventory_logs) for dynamic tracking details (Ports Data, Quantity)
  Future<void> _fetchDetails() async {
    try {
      final eq = await ApiService.getEquipmentById(widget.equipmentId);
      
      int portCount = 0;
      int quantity = 0;
      List<Map<String, dynamic>> portsData = [];
      
      // Fetch the latest inventory log from Firestore to extract port metadata
      final invSnap = await FirebaseFirestore.instance
          .collection('inventory_logs')
          .where('equipment_id', isEqualTo: widget.equipmentId.toString())
          .get();

      if (invSnap.docs.isNotEmpty) {
        final docs = invSnap.docs.toList();
        if (docs.length > 1) {
          docs.sort((a, b) {
            final t1 = (a.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
            final t2 = (b.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
            return t2.compareTo(t1);
          });
        }
        final latestData = docs.first.data();
        portCount = latestData['port_count'] ?? 0;
        quantity = latestData['quantity'] ?? 0;
        if (latestData['ports_data'] != null) {
          portsData = List<Map<String, dynamic>>.from(latestData['ports_data']);
        }
      }

      if (mounted) {
        setState(() {
          _equipment = eq;
          _portCount = portCount;
          _quantity = quantity;
          _portsData = portsData;
          _isLoading = false;
          if (eq == null) {
            _error = 'Equipment not found in database.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load details: $e';
          _isLoading = false;
        });
      }
    }
  }

  // --- UI HELPERS ---
  // Reusable widget to standardize how details (like Brand, Room, Cabinet) are displayed.
  Widget _buildDetailRow(String label, String value, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, color: const Color(kColorAccent).withOpacity(0.7), size: 20),
            const SizedBox(width: 16),
          ],
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(color: Color(kColorText2), fontSize: 14)),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(color: Color(kColorText), fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(
        title: const Text('Equipment Details'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || _equipment == null
              ? Center(
                  child: Text(
                    _error ?? 'Unknown error',
                    style: const TextStyle(color: Color(kColorError), fontSize: 16),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(kColorSurface),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(kColorBorder)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    _equipment!.unitName,
                                    style: const TextStyle(color: Color(kColorAccent), fontSize: 22, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: _equipment!.isActive ? const Color(kColorSuccess).withOpacity(0.15) : const Color(kColorError).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: _equipment!.isActive ? const Color(kColorSuccess).withOpacity(0.5) : const Color(kColorError).withOpacity(0.5)),
                                  ),
                                  child: Text(
                                    _equipment!.isActive ? 'Active' : 'Inactive',
                                    style: TextStyle(color: _equipment!.isActive ? const Color(kColorSuccess) : const Color(kColorError), fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 40, color: Color(kColorBorder)),
                            _buildDetailRow('Manufacturer', _equipment!.manufacturer, icon: Icons.branding_watermark),
                            _buildDetailRow('Room', _equipment!.room, icon: Icons.meeting_room),
                            _buildDetailRow('Cabinet', _equipment!.cabinet, icon: Icons.dns),
                            _buildDetailRow('Quantity', _quantity.toString(), icon: Icons.numbers),
                            _buildDetailRow('Ports', _portCount.toString(), icon: Icons.settings_ethernet),
                            _buildDetailRow('Description', _equipment!.description ?? '', icon: Icons.description),
                            if (_portsData.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              const Row(
                                children: [
                                  Icon(Icons.hub_outlined, color: Color(kColorAccent), size: 20),
                                  SizedBox(width: 16),
                                  Text('Port Connections', style: TextStyle(color: Color(kColorText2), fontSize: 14)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(kColorSurface2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _portsData.map((p) {
                                    final name = p['name']?.toString().trim() ?? 'Port';
                                    final desc = p['description']?.toString().trim() ?? '';
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(color: const Color(kColorBg), borderRadius: BorderRadius.circular(4), border: Border.all(color: const Color(kColorBorder))),
                                      child: RichText(text: TextSpan(children: [
                                        TextSpan(text: name, style: const TextStyle(color: Color(kColorAccent), fontSize: 12, fontWeight: FontWeight.bold)),
                                        if (desc.isNotEmpty) TextSpan(text: ' - $desc', style: const TextStyle(color: Color(kColorText), fontSize: 12)),
                                      ])),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}