import 'package:flutter/material.dart';
import '../config/constants.dart';
import '../services/api_service.dart';

class UpdatePortScreen extends StatefulWidget {
  final String qrData;
  final String unitName;
  final int equipmentId;

  const UpdatePortScreen({
    super.key,
    required this.qrData,
    required this.unitName,
    required this.equipmentId,
  });

  @override
  State<UpdatePortScreen> createState() => _UpdatePortScreenState();
}

class _UpdatePortScreenState extends State<UpdatePortScreen> {
  int _qty = 1;
  int _ports = 1;
  bool _isSubmitting = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCurrentValues();
  }

  Future<void> _fetchCurrentValues() async {
    try {
      // Fetch the history to get the current quantity and port count
      final logs = await ApiService.getInventoryLog(equipmentId: widget.equipmentId);
      if (!mounted) return;

      // Find the most recent actual scan
      final recentScans = logs.where((l) => l.status == 'scanned').toList();
      if (recentScans.isNotEmpty) {
        final latest = recentScans.first;
        setState(() {
          _qty = latest.quantity > 0 ? latest.quantity : 1;
          _ports = latest.portCount > 0 ? latest.portCount : 1;
        });
      }
    } catch (e) {
      // Default to 1 if fetch fails
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    
    try {
      // Submitting the scan using the existing ApiService method
      final res = await ApiService.postScan(
        qrData: widget.qrData,
        quantity: _qty,
        portCount: _ports,
        loggedBy: 'mobile',
      );
      
      if (!mounted) return;
      
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Quantity & Ports updated successfully!'),
            backgroundColor: Color(kColorSuccess),
          ),
        );
        // Pop the screen and return true to indicate success to the scanner
        Navigator.of(context).pop(true); 
      } else {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['error']?.toString() ?? 'Update failed.'),
            backgroundColor: const Color(kColorError),
          ),
        );
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(kColorError),
          ),
        );
      }
    }
  }

  Widget _buildCounter({
    required String title,
    required String subtitle,
    required int value,
    required VoidCallback onDec,
    required VoidCallback onInc,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(kColorSurface),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(kColorBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Color(kColorText), fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: Color(kColorText2), fontSize: 13)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline, size: 32, color: Color(kColorText2)),
            onPressed: onDec,
          ),
          SizedBox(
            width: 48,
            child: Text(
              value.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(kColorText), fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 32, color: Color(kColorAccent)),
            onPressed: onInc,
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
        title: const Text('Update Quantity & Port'),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Updating: ${widget.unitName}',
              style: const TextStyle(color: Color(kColorAccent), fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Adjust the current quantity and port count for this equipment.',
              style: TextStyle(color: Color(kColorText2), fontSize: 14),
            ),
            const SizedBox(height: 32),
            
            _buildCounter(
              title: 'Quantity',
              subtitle: 'Number of units logged',
              value: _qty,
              onDec: () => setState(() { if (_qty > 0) _qty--; }),
              onInc: () => setState(() => _qty++),
            ),
            const SizedBox(height: 16),
            _buildCounter(
              title: 'Port Count',
              subtitle: 'Active / configured ports',
              value: _ports,
              onDec: () => setState(() { if (_ports > 0) _ports--; }),
              onInc: () => setState(() => _ports++),
            ),
            
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSubmitting
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Submit Update', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}