import 'package:flutter/material.dart';
import '../config/constants.dart';
import '../services/api_service.dart';
import '../models/equipment.dart';

class EquipmentDetailsScreen extends StatefulWidget {
  final int equipmentId;

  const EquipmentDetailsScreen({super.key, required this.equipmentId});

  @override
  State<EquipmentDetailsScreen> createState() => _EquipmentDetailsScreenState();
}

class _EquipmentDetailsScreenState extends State<EquipmentDetailsScreen> {
  Equipment? _equipment;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    try {
      final eq = await ApiService.getEquipmentById(widget.equipmentId);
      if (mounted) {
        setState(() {
          _equipment = eq;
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
                            _buildDetailRow('Brand', _equipment!.brand, icon: Icons.branding_watermark),
                            _buildDetailRow('Room', _equipment!.room, icon: Icons.meeting_room),
                            _buildDetailRow('Cabinet', _equipment!.cabinet, icon: Icons.dns),
                            _buildDetailRow('Description', _equipment!.description ?? '', icon: Icons.description),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}