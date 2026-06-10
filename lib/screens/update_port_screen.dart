import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/constants.dart';
import '../services/api_service.dart';
import '../services/app_state_service.dart';

class UpdatePortScreen extends StatefulWidget {
  final String qrData;
  final String unitName;
  final dynamic equipmentId;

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
  final _formKey = GlobalKey<FormState>();
  final _qtyCtrl = TextEditingController(text: '1');
  final _portCountCtrl = TextEditingController(text: '0');

  int _numberOfPorts = 0;
  List<TextEditingController> _portNameControllers = [];
  List<TextEditingController> _portDescControllers = [];
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _fetchExistingData();
  }

  Future<void> _fetchExistingData() async {
    if (widget.equipmentId == null) return;
    try {
      final invSnap = await FirebaseFirestore.instance
          .collection('inventory_logs')
          .where('equipment_id', isEqualTo: widget.equipmentId.toString())
          .get();

      if (invSnap.docs.isNotEmpty && mounted) {
        final docs = invSnap.docs.toList();
        if (docs.length > 1) {
          docs.sort((a, b) {
            final t1 = (a.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
            final t2 = (b.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
            return t2.compareTo(t1);
          });
        }
        final latestData = docs.first.data();
        setState(() {
          _qtyCtrl.text = (latestData['quantity'] ?? 0).toString();
          _portCountCtrl.text = (latestData['port_count'] ?? 0).toString();
          _updatePortFields(_portCountCtrl.text);

          if (latestData['ports_data'] != null) {
            final portsList = List<Map<String, dynamic>>.from(latestData['ports_data']);
            for (int i = 0; i < portsList.length && i < _portNameControllers.length; i++) {
              _portNameControllers[i].text = portsList[i]['name'] ?? 'Port ${i + 1}';
              _portDescControllers[i].text = portsList[i]['description'] ?? '';
            }
          }
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _portCountCtrl.dispose();
    for (var c in _portNameControllers) { c.dispose(); }
    for (var c in _portDescControllers) { c.dispose(); }
    super.dispose();
  }

  void _updatePortFields(String value) {
    setState(() {
      _numberOfPorts = int.tryParse(value) ?? 0;
      if (_numberOfPorts > 100) _numberOfPorts = 100;

      while (_portNameControllers.length < _numberOfPorts) {
        int current = _portNameControllers.length + 1;
        _portNameControllers.add(TextEditingController(text: 'Port $current'));
        _portDescControllers.add(TextEditingController());
      }

      // Intentionally avoiding removing/disposing controllers here so accidental backspaces don't delete typed text.
    });
  }

  void _addSinglePort() {
    setState(() {
      _numberOfPorts++;
      _portCountCtrl.text = _numberOfPorts.toString();
      _portNameControllers.add(TextEditingController(text: 'Port $_numberOfPorts'));
      _portDescControllers.add(TextEditingController());
    });
  }

  void _removePort(int index) {
    setState(() {
      _portNameControllers[index].dispose();
      _portDescControllers[index].dispose();
      _portNameControllers.removeAt(index);
      _portDescControllers.removeAt(index);
      _numberOfPorts--;
      _portCountCtrl.text = _numberOfPorts.toString();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);

    int quantity = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    int portCount = _numberOfPorts;

    List<Map<String, dynamic>> portsData = [];
    for (int i = 0; i < portCount; i++) {
      if (i < _portNameControllers.length) {
        portsData.add({
          'name': _portNameControllers[i].text.trim(),
          'description': _portDescControllers[i].text.trim(),
        });
      }
    }

    final res = await ApiService.postScan(
      qrData: widget.qrData,
      quantity: quantity,
      portCount: portCount,
      portsData: portsData,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res['success'] == true) {
      AppStateService().notifyEquipmentUpdated();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Update successful'), backgroundColor: Color(kColorSuccess)),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${res['error']}'), backgroundColor: const Color(kColorError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(title: Text('Update ${widget.unitName}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _qtyCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Color(kColorText)),
                      decoration: const InputDecoration(labelText: 'Quantity'),
                      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _portCountCtrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Color(kColorText)),
                      decoration: const InputDecoration(labelText: 'Number of Ports'),
                      onChanged: _updatePortFields,
                      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Port Configurations', style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 16)),
                  TextButton.icon(
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Port'),
                    onPressed: _addSinglePort,
                    style: TextButton.styleFrom(foregroundColor: const Color(kColorAccent)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_numberOfPorts > 0)
                ...List.generate(_numberOfPorts, (index) => Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Port ${index + 1}', style: const TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold)),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Color(kColorError), size: 20),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                onPressed: () => _removePort(index),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _portNameControllers[index],
                            style: const TextStyle(color: Color(kColorText)),
                            decoration: const InputDecoration(labelText: 'Port Name', hintText: 'e.g. eth0'),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _portDescControllers[index],
                            style: const TextStyle(color: Color(kColorText)),
                            decoration: const InputDecoration(labelText: 'Description', hintText: 'Where is it connected?'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: _submitting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save),
                  label: Text(_submitting ? 'Saving...' : 'Save Updates'),
                  onPressed: _submitting ? null : _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}