import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../config/constants.dart';
import 'update_port_screen.dart';
import 'equipment_details_screen.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final _ctrl = MobileScannerController();
  bool _processing = false;
  Map<String, dynamic>? _lastResult;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null) return;

    HapticFeedback.vibrate();

    setState(() { _processing = true; _lastResult = null; });
    _ctrl.stop();

    try {
      // Try to parse the JSON formatted QR code
      final Map<String, dynamic> decodedData = jsonDecode(code);
      final String unitName = decodedData['unit_name']?.toString() ?? 'Equipment';
      
      final dynamic rawId = decodedData['equipment_id'] ?? decodedData['id'];
      final int? equipmentId = rawId != null ? int.tryParse(rawId.toString()) : null;

      await _showModernOptionsDialog(code, unitName, equipmentId);
    } catch (e) {
      setState(() => _processing = false);
      _ctrl.start();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid equipment QR code detected.'),
            backgroundColor: Color(kColorError),
          ),
        );
      }
    }
  }

  Future<void> _showModernOptionsDialog(String qrData, String unitName, int? equipmentId) async {
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: const Color(kColorSurface),
          elevation: 8,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(kColorAccent).withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.qr_code_scanner, color: Color(kColorAccent), size: 36),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Equipment Scanned',
                  style: TextStyle(color: Color(kColorText), fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Choose an action for $unitName',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(kColorText2), fontSize: 14),
                ),
                const SizedBox(height: 32),
                if (equipmentId != null) ...[
                  _buildOptionButton(
                    icon: Icons.edit_note,
                    label: 'Update Quantity / Port',
                    color: const Color(kColorAccent),
                    onTap: () => Navigator.pop(dialogContext, 'update'),
                  ),
                  const SizedBox(height: 12),
                  _buildOptionButton(
                    icon: Icons.info_outline,
                    label: 'View Details',
                    color: const Color(kColorSuccess),
                    onTap: () => Navigator.pop(dialogContext, 'details'),
                  ),
                  const SizedBox(height: 16),
                ],
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, 'cancel'),
                  child: const Text('Cancel', style: TextStyle(color: Color(kColorText2), fontSize: 15)),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;

    if (result == 'update' && equipmentId != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => UpdatePortScreen(
            qrData: qrData, 
            unitName: unitName,
            equipmentId: equipmentId,
          ),
        ),
      );
    } else if (result == 'details' && equipmentId != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => EquipmentDetailsScreen(equipmentId: equipmentId),
        ),
      );
    }

    // Always resume scanner after navigating back
    setState(() { _processing = false; _lastResult = null; });
    _ctrl.start();
  }

  Widget _buildOptionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            Icon(Icons.chevron_right, color: color.withOpacity(0.5)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR Scanner')),
      body: _lastResult != null ? _buildResult() : _buildScanner(),
    );
  }

  Widget _buildScanner() {
    return Stack(
      children: [
        MobileScanner(
          controller: _ctrl,
          onDetect: _onDetect,
        ),
        // Overlay frame
        Center(
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(kColorAccent), width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        if (_processing)
          Container(
            color: Colors.black54,
            child: const Center(child: CircularProgressIndicator()),
          ),
        const Positioned(
          bottom: 24,
          left: 0, right: 0,
          child: Center(
            child: Text('Point camera at a CFNM QR code',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
          ),
        ),
      ],
    );
  }

  Widget _buildResult() {
    final res  = _lastResult!;
    final ok   = res['success'] == true;
    final equip = res['equipment'] as Map<String, dynamic>?;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Icon(ok ? Icons.check_circle : Icons.error,
              color: Color(ok ? kColorSuccess : kColorError), size: 72),
          const SizedBox(height: 16),
          Text(ok ? 'Scan Logged!' : 'Scan Failed',
              style: TextStyle(
                  color: Color(ok ? kColorSuccess : kColorError),
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
          if (!ok) ...[
            const SizedBox(height: 8),
            Text(res['error']?.toString() ?? res['reason']?.toString() ?? '',
                style: const TextStyle(color: Color(kColorText2))),
          ],
          if (ok && equip != null) ...[
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _resultRow('Equipment', equip['unit_name']?.toString() ?? ''),
                    _resultRow('Brand',     equip['brand']?.toString() ?? ''),
                    _resultRow('Port Type', equip['port_type_name']?.toString() ?? '—'),
                    _resultRow('Status',    equip['is_active']?.toString() == '1' ? 'Active' : 'Inactive'),
                    if (res['logged'] != null) ...[
                      const Divider(height: 24),
                      _resultRow('Qty Logged',    res['logged']['quantity']?.toString() ?? ''),
                      _resultRow('Ports Logged',  res['logged']['port_count']?.toString() ?? ''),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 32),
          ElevatedButton.icon(
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scan Another'),
            onPressed: () {
              setState(() => _lastResult = null);
              _ctrl.start();
            },
          ),
        ],
      ),
    );
  }

  Widget _resultRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(label,
                  style: const TextStyle(color: Color(kColorText2), fontSize: 13)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      color: Color(kColorText),
                      fontWeight: FontWeight.w500,
                      fontSize: 13)),
            ),
          ],
        ),
      );
}
