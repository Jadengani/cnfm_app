import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/constants.dart';
import '../services/api_service.dart';
import 'update_port_screen.dart';
import '../app_drawer.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> with WidgetsBindingObserver {
  // --- STATE VARIABLES ---
  // Manage the camera controller and the state of the current scanning process
  final _ctrl = MobileScannerController();
  bool _processing = false;
  Map<String, dynamic>? _lastResult;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ctrl.dispose();
    super.dispose();
  }

  // --- LIFECYCLE MANAGEMENT ---
  // Automatically pause the camera when the app goes into the background to save battery
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Resume the camera if we are not actively processing a scan or viewing a result
      if (!_processing && _lastResult == null) {
        _ctrl.start();
      }
    } else if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      // Stop the camera when the app goes into the background
      _ctrl.stop();
    }
  }

  // --- QR DETECTION ---
  // Triggered every time the camera sees a barcode/QR code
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
      final dynamic equipmentId = rawId?.toString();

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

  // --- DIALOGS ---
  // Shows a popup allowing the user to either update the inventory or just view the details
  Future<void> _showModernOptionsDialog(String qrData, String unitName, dynamic equipmentId) async {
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
      await _showDetailsDialog(equipmentId);
    }

    // Always resume scanner after navigating back
    setState(() { _processing = false; _lastResult = null; });
    _ctrl.start();
  }

  // Fetches and displays the full current details of an Equipment item directly from the scanner.
  // Identical to the details view in the Equipment Hub and Dashboard.
  Future<void> _showDetailsDialog(dynamic equipmentId) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final eq = await ApiService.getEquipmentById(equipmentId);
      if (!mounted) return;
      Navigator.pop(context); // Pop loading

      if (eq == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Equipment details not found.')),
        );
        return;
      }

      int quantity = 0;
      int portCount = 0;
      List<Map<String, dynamic>> portsData = [];
      final invSnap = await FirebaseFirestore.instance
          .collection('inventory_logs')
          .where('equipment_id', isEqualTo: equipmentId)
          .get();
      if (invSnap.docs.isNotEmpty) {
        final docs = invSnap.docs.toList();
        docs.sort((a, b) {
          final t1 = (a.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
          final t2 = (b.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
          return t2.compareTo(t1);
        });
        final latestData = docs.first.data();
        quantity = latestData['quantity'] ?? 0;
        portCount = latestData['port_count'] ?? 0;
        if (latestData['ports_data'] != null) {
          portsData = List<Map<String, dynamic>>.from(latestData['ports_data']);
        }
      }

      final statusLabel = eq.isActive ? 'Active' : 'Inactive';
      final statusColor = eq.isActive ? const Color(kColorSuccess) : const Color(kColorWarning);
      final lastUpdated = eq.updatedAt != null ? DateFormat('MMMM d, yyyy - h:mm a').format(eq.updatedAt!.toLocal()) : 'N/A';

      String qrData = jsonEncode({
        'app_id': 'cfnm_app',
        'equipment_id': eq.id,
        'unit_name': eq.unitName,
        'manufacturer': eq.manufacturer,
        'room': eq.room,
        'cabinet': eq.cabinet,
      });

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(eq.unitName, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black, fontSize: 18), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Center(
                child: SizedBox(
                  width: 200,
                  height: 200,
                  child: QrImageView(
                    data: qrData,
                    version: QrVersions.auto,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('${eq.manufacturer}\n${eq.room} / ${eq.cabinet}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
              const Divider(color: Colors.black12, height: 24),
              _buildPopupRow('Description', eq.description != null && eq.description!.isNotEmpty ? eq.description! : 'N/A'),
              _buildPopupRow('Quantity', quantity.toString()),
              _buildPopupRow('Ports', portCount.toString()),
              if (portsData.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Port Connections:', style: TextStyle(color: Colors.black54, fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: portsData.map((p) {
                      final name = p['name']?.toString().trim() ?? 'Port';
                      final desc = p['description']?.toString().trim() ?? '';
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4), border: Border.all(color: Colors.grey.shade300)),
                        child: RichText(text: TextSpan(children: [
                          TextSpan(text: name, style: TextStyle(color: Colors.blue.shade700, fontSize: 12, fontWeight: FontWeight.bold)),
                          if (desc.isNotEmpty) TextSpan(text: ' - $desc', style: const TextStyle(color: Colors.black87, fontSize: 12)),
                        ])),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              _buildPopupRow('Status', statusLabel, color: statusColor),
              _buildPopupRow('Last Updated', lastUpdated),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // --- UI HELPERS ---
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

  Widget _buildPopupRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 90, child: Text(label, style: const TextStyle(color: Colors.black54, fontSize: 13))),
          Expanded(child: Text(value, style: TextStyle(color: color ?? Colors.black87, fontSize: 13, fontWeight: color != null ? FontWeight.bold : FontWeight.w500))),
        ],
      ),
    );
  }

  // --- MAIN UI ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(currentScreen: AppScreen.scanner),
      appBar: AppBar(title: const Text('Scanner')),
      body: _lastResult != null ? _buildResult() : _buildScanner(),
    );
  }

  // Builds the camera view with an overlay frame to guide the user's aim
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

  // Displays the outcome of a scan action (Success/Failure) if the user submits an update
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
                    _resultRow('Manufacturer',     equip['manufacturer']?.toString() ?? ''),
                    _resultRow('Port Type', equip['port_type_name']?.toString() ?? '—'),
                    _resultRow('Status',    equip['is_active']?.toString() == '1' ? 'Active' : 'Inactive'),
                    if (res['logged'] != null) ...[
                      const Divider(height: 24),
                      _resultRow('Qty Logged',    res['logged']['quantity']?.toString() ?? ''),
                      _resultRow('Ports Logged',  res['logged']['port_count']?.toString() ?? ''),
                    if (res['logged']['ports_data'] != null && (res['logged']['ports_data'] as List).isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text('Port Connections:', style: TextStyle(color: Color(kColorText2), fontSize: 13, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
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
                          children: (res['logged']['ports_data'] as List).map((p) {
                            final name = p['name']?.toString().trim() ?? 'Port';
                            final desc = p['description']?.toString().trim() ?? '';
                            return Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(kColorBg), borderRadius: BorderRadius.circular(4), border: Border.all(color: const Color(kColorBorder))), child: RichText(text: TextSpan(children: [
                              TextSpan(text: name, style: const TextStyle(color: Color(kColorAccent), fontSize: 12, fontWeight: FontWeight.bold)),
                              if (desc.isNotEmpty) TextSpan(text: ' - $desc', style: const TextStyle(color: Color(kColorText), fontSize: 12)),
                            ])));
                          }).toList(),
                        ),
                      ),
                    ],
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
