import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../config/constants.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../services/app_state_service.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_drawer.dart';

class RegisterEquipmentScreen extends StatefulWidget {
  const RegisterEquipmentScreen({super.key});

  @override
  RegisterEquipmentScreenState createState() => RegisterEquipmentScreenState();
}

class RegisterEquipmentScreenState extends State<RegisterEquipmentScreen> with TickerProviderStateMixin {
  // --- MAIN SCREEN STATE ---
  late TabController _tabController;

  // GlobalKeys allow us to access the state of the forms inside the tabs
  // so we can call their `resetForm()` methods remotely.
  final GlobalKey<RegisterFormState> _registerKey = GlobalKey();
  final GlobalKey<DeleteFormState> _deleteKey = GlobalKey();
  final GlobalKey<RenameFormState> _renameKey = GlobalKey();
  final GlobalKey<UpdateInventoryFormState> _updateKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Resets the screen to its initial state.
  /// This can be called from parent widgets (e.g., via a GlobalKey) or navigation logic.
  void resetScreen() {
    if (!mounted) return;
    
    // Reset the tab to the first one
    _tabController.animateTo(0);

    // Reset all inner forms
    _registerKey.currentState?.resetForm();
    _deleteKey.currentState?.resetForm();
    _renameKey.currentState?.resetForm();
    _updateKey.currentState?.resetForm();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      drawer: const AppDrawer(currentScreen: AppScreen.registerEquipment),
      appBar: AppBar(
        title: const Text('Equipment Management'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.center,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: const Color(kColorAccent).withOpacity(0.15),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(kColorAccent).withOpacity(0.5)),
          ),
          labelPadding: const EdgeInsets.symmetric(horizontal: 20.0),
          dividerColor: Colors.transparent,
          tabs: const [
            Tab(text: 'Register'),
            Tab(text: 'Delete'),
            Tab(text: 'Rename'),
            Tab(text: 'Update'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          RegisterForm(key: _registerKey),
          DeleteForm(key: _deleteKey),
          RenameForm(key: _renameKey),
          UpdateInventoryForm(key: _updateKey),
        ],
      ),
    );
  }
}

// --- TAB 1: REGISTER FORM WIDGET ---

class RegisterForm extends StatefulWidget {
  const RegisterForm({super.key});

  @override
  RegisterFormState createState() => RegisterFormState();
}

class RegisterFormState extends State<RegisterForm> {
  // Controllers for all text inputs in the Register tab
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _manufacturerCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _roomCtrl = TextEditingController();
  final _cabinetCtrl = TextEditingController();

  bool _isActive = true;
  bool _submitting = false;
  String? _error;
  final _appState = AppStateService();

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(_onRegisterNameChanged);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _manufacturerCtrl.dispose();
    _descCtrl.dispose();
    _roomCtrl.dispose();
    _cabinetCtrl.dispose();
    _nameCtrl.removeListener(_onRegisterNameChanged);
    super.dispose();
  }

  // Clears the generated QR code when the user starts typing a new name
  // to prevent exporting a QR code with stale/mismatched data.
  void _onRegisterNameChanged() {
    if (_nameCtrl.text.isNotEmpty && _appState.lastGeneratedQrData != null) {
      if (mounted) {
        setState(() {
          _appState.lastGeneratedQrData = null;
        });
      }
    }
  }

  void resetForm() {
    _formKey.currentState?.reset();
    _nameCtrl.clear();
    _manufacturerCtrl.clear();
    _descCtrl.clear();
    _roomCtrl.clear();
    _cabinetCtrl.clear();
    if (mounted) {
      setState(() {
        _isActive = true;
        _appState.lastGeneratedQrData = null;
      });
    }
  }

  // Handles data validation, user confirmation, and API submission for registering equipment
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final confirmed = await _showConfirmationDialog(
      context: context,
      title: 'Register Equipment?',
      message: 'Are you sure you want to register "${_nameCtrl.text.trim()}" to ${_roomCtrl.text.trim()} / Cabinet ${_cabinetCtrl.text.trim()}?',
      confirmText: 'Register',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _submitting = true;
      _error = null;
      _appState.lastGeneratedQrData = null;
    });

    try {
      final res = await ApiService.registerEquipment(
        unitName: _nameCtrl.text.trim(),
        manufacturer: _manufacturerCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        room: _roomCtrl.text.trim(),
        cabinet: _cabinetCtrl.text.trim(),
        isActive: _isActive,
      );

      if (!mounted) return;

      if (res['success'] == true) {
        AppStateService().notifyEquipmentUpdated();
        setState(() {
          _appState.lastGeneratedQrData = res['qr_data']?.toString();
          _submitting = false;
        });
        resetForm();
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Registration failed (Unknown Error)';
          _submitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error: $e';
          _submitting = false;
        });
      }
    }
  }

  // --- QR EXPORT LOGIC ---
  // Generates a high-resolution QR Code image locally and opens the native share sheet.
  // Same underlying mechanism as in the Equipment Hub Screen.
  Future<void> _shareOrSaveQrCode() async {
    final qrData = _appState.lastGeneratedQrData;
    if (qrData == null) return;

    try {
      // Extract the unit name from the JSON payload in the QR data
      String unitName = 'Equipment';
      try {
        final decoded = jsonDecode(qrData) as Map<String, dynamic>;
        unitName = decoded['unit_name']?.toString() ?? 'Equipment';
      } catch (_) {}

      final qrValidationResult = QrValidator.validate(
        data: qrData,
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.H,
      );

      if (qrValidationResult.status == QrValidationStatus.valid) {
        final qrCode = qrValidationResult.qrCode!;
        final painter = QrPainter.withQr(
          qr: qrCode,
          dataModuleStyle: const QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: Color(0xFF000000),
          ),
          eyeStyle: const QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: Color(0xFF000000),
          ),
          gapless: true,
        );

        // Setup dimensions: 512x512 for QR code + 80 pixels for text padding below
        const double qrSize = 512;
        const double bottomPadding = 80;
        const double totalWidth = qrSize;
        const double totalHeight = qrSize + bottomPadding;

        // Create an off-screen canvas to draw the image and text
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);

        // Draw white background
        final bgPaint = Paint()..color = const Color(0xFFFFFFFF);
        canvas.drawRect(const Rect.fromLTWH(0, 0, totalWidth, totalHeight), bgPaint);

        // Draw QR Code
        painter.paint(canvas, const Size(qrSize, qrSize));

        // Draw Unit Name Text
        final textPainter = TextPainter(
          text: TextSpan(
            text: unitName,
            style: const TextStyle(color: Color(0xFF000000), fontSize: 40, fontWeight: FontWeight.bold),
          ),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
        );
        textPainter.layout(minWidth: totalWidth, maxWidth: totalWidth);
        final textY = qrSize + (bottomPadding - textPainter.height) / 2;
        textPainter.paint(canvas, Offset(0, textY));

        // Convert the canvas recording into an image file
        final picture = recorder.endRecording();
        final img = await picture.toImage(totalWidth.toInt(), totalHeight.toInt());
        final picData = await img.toByteData(format: ui.ImageByteFormat.png);

        if (picData != null) {
          final tempDir = await getTemporaryDirectory();
          final safeName = unitName.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
          final file = File('${tempDir.path}/qr_code_$safeName.png');
          await file.writeAsBytes(picData.buffer.asUint8List());

          // Trigger the native share sheet which includes the "Save Image" option
          await Share.shareXFiles(
            [XFile(file.path)],
            text: 'QR Code for $unitName',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to process QR Code: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _field(
                    ctrl: _nameCtrl,
                    label: 'Unit Name',
                    hint: 'e.g. Switch-A1',
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  _field(
                    ctrl: _manufacturerCtrl,
                    label: 'Manufacturer',
                    hint: 'e.g. Cisco',
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  _field(
                    ctrl: _descCtrl,
                    label: 'Description (optional)',
                    hint: 'Any notes…',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  _field(
                    ctrl: _roomCtrl,
                    label: 'Room',
                    hint: 'e.g. Server Room A',
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  _field(
                    ctrl: _cabinetCtrl,
                    label: 'Cabinet',
                    hint: 'e.g. 01',
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('Active', style: TextStyle(color: Color(kColorText))),
                      const Spacer(),
                      Switch(
                        value: _isActive,
                        activeThumbColor: const Color(kColorAccent),
                        onChanged: (v) => setState(() => _isActive = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_error != null) ...[
                    _ErrorMessage(message: _error!),
                    const SizedBox(height: 16),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: _submitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.add_box_outlined),
                      label: Text(_submitting ? 'Registering…' : 'Register Equipment'),
                      onPressed: _submitting ? null : _submit,
                    ),
                  ),
                  if (_appState.lastGeneratedQrData != null) ...[
                    const SizedBox(height: 32),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(kColorSuccess).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(kColorSuccess).withOpacity(0.4)),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.check_circle, color: Color(kColorSuccess), size: 36),
                          const SizedBox(height: 8),
                          const Text('Equipment registered!',
                              style: TextStyle(
                                  color: Color(kColorSuccess),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                          const SizedBox(height: 16),
                          const Text('QR Code', style: TextStyle(color: Color(kColorText2), fontSize: 12)),
                          const SizedBox(height: 8),
                          Container(
                            color: Colors.white,
                            padding: const EdgeInsets.all(12),
                            child: QrImageView(
                              data: _appState.lastGeneratedQrData!,
                              version: QrVersions.auto,
                              errorCorrectionLevel: QrErrorCorrectLevel.H,
                              size: 240, // Increased from 160 to 240 for easier scanning
                            ),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.download, size: 18),
                            label: const Text('Save / Share Image'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(kColorSuccess),
                              side: BorderSide(color: const Color(kColorSuccess).withOpacity(0.5)),
                            ),
                            onPressed: _shareOrSaveQrCode,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- TAB 2: DELETE FORM WIDGET ---

class DeleteForm extends StatefulWidget {
  const DeleteForm({super.key});

  @override
  DeleteFormState createState() => DeleteFormState();
}

class DeleteFormState extends State<DeleteForm> {
  // Form Controllers
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _manufacturerCtrl = TextEditingController();
  final _roomCtrl = TextEditingController();
  final _cabinetCtrl = TextEditingController();

  bool _submitting = false;
  String? _error;
  
  // Search state variables
  Equipment? _selectedForDelete;
  List<Equipment> _suggestions = [];
  Timer? _debounce;
  int _portCount = 0;
  List<Map<String, dynamic>> _portsData = [];

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _manufacturerCtrl.dispose();
    _roomCtrl.dispose();
    _cabinetCtrl.dispose();
    _nameCtrl.removeListener(_onNameChanged);
    _debounce?.cancel();
    super.dispose();
  }

  void resetForm() {
    _formKey.currentState?.reset();
    _nameCtrl.clear();
    _manufacturerCtrl.clear();
    _roomCtrl.clear();
    _cabinetCtrl.clear();
    if (mounted) {
      setState(() {
        _selectedForDelete = null;
        _suggestions = [];
        _error = null;
        _portCount = 0;
        _portsData = [];
      });
    }
  }

  // Pulls the latest inventory metadata (like port definitions) from Firestore for context
  Future<void> _fetchLatestPorts(String equipmentId) async {
    try {
      final invSnap = await FirebaseFirestore.instance
          .collection('inventory_logs')
          .where('equipment_id', isEqualTo: equipmentId)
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
          _portCount = latestData['port_count'] ?? 0;
          _portsData = latestData['ports_data'] != null ? List<Map<String, dynamic>>.from(latestData['ports_data']) : [];
        });
      }
    } catch (_) {
      if (mounted) setState(() { _portCount = 0; _portsData = []; });
    }
  }

  // Debounced trigger that fetches autocomplete suggestions as the user types
  void _onNameChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      final suggestions = await _fetchSuggestions(context, _nameCtrl.text);
      if (mounted) setState(() => _suggestions = suggestions);
    });
  }

  // Handles confirmation and API call for deleting an equipment record
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final confirmed = await _showConfirmationDialog(
      context: context,
      title: 'Delete Equipment?',
      message: 'This will permanently delete the equipment record:\n\n'
          '${_nameCtrl.text.trim()} (${_manufacturerCtrl.text.trim()})\n'
          'from ${_roomCtrl.text.trim()} - ${_cabinetCtrl.text.trim()}',
      confirmText: 'Delete',
      isDestructive: true,
    );

    if (!confirmed || !mounted) return;

    if (_selectedForDelete == null) {
      setState(() => _error = 'Please search and select an equipment to delete.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final res = await ApiService.deleteEquipment(equipmentId: _selectedForDelete!.id!);

      if (!mounted) return;

      if (res['success'] == true) {
        AppStateService().notifyEquipmentUpdated();
        resetForm();
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Equipment deleted successfully'), backgroundColor: Color(kColorSuccess)),
        );
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Deletion failed';
          _submitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Type a unit name to search for an equipment and select it from the list to populate the fields.',
                    style: TextStyle(color: Color(kColorText2), fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  _field(
                    ctrl: _nameCtrl,
                    label: 'Unit Name',
                    hint: 'e.g. Switch-A1',
                  ),
                  _buildSuggestionsList(_suggestions, (eq) {
                    if (mounted) { // When a suggestion is tapped
                      _nameCtrl.removeListener(_onNameChanged); // Temporarily stop listening to prevent re-searching
                      setState(() {
                        _selectedForDelete = eq;
                        _nameCtrl.text = eq.unitName;
                        _manufacturerCtrl.text = eq.manufacturer;
                        _roomCtrl.text = eq.room;
                        _cabinetCtrl.text = eq.cabinet;
                        _suggestions = []; // Clear suggestions to hide the list
                        _error = null;
                      });
                      if (eq.id != null) _fetchLatestPorts(eq.id!);
                      _nameCtrl.addListener(_onNameChanged); // Start listening again
                      FocusScope.of(context).unfocus(); // Hide keyboard
                    }
                  }),
                  const SizedBox(height: 16),
                  _field(
                    ctrl: _manufacturerCtrl,
                    label: 'Manufacturer',
                    hint: 'e.g. Cisco',
                    enabled: false,
                  ),
                  const SizedBox(height: 16),
                  _field(
                    ctrl: _roomCtrl,
                    label: 'Room',
                    hint: 'e.g. Server Room A',
                    enabled: false,
                  ),
                  const SizedBox(height: 16),
                  _field(
                    ctrl: _cabinetCtrl,
                    label: 'Cabinet',
                    hint: 'e.g. 01',
                    enabled: false,
                  ),
                  const SizedBox(height: 16),
                  if (_portCount > 0) ...[
                    const Text('Port Connections', style: TextStyle(color: Color(kColorText2), fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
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
                            child: RichText(
                              text: TextSpan(children: [
                                TextSpan(text: name, style: const TextStyle(color: Color(kColorAccent), fontSize: 12, fontWeight: FontWeight.bold)),
                                if (desc.isNotEmpty) TextSpan(text: ' - $desc', style: const TextStyle(color: Color(kColorText), fontSize: 12)),
                              ]),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (_error != null) ...[
                    _ErrorMessage(message: _error!),
                    const SizedBox(height: 16),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: _submitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.delete_outline),
                      label: Text(_submitting ? 'Deleting…' : 'Delete Equipment'),
                      onPressed: _submitting || _selectedForDelete == null ? null : _submit,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- TAB 3: RENAME FORM WIDGET ---

class RenameForm extends StatefulWidget {
  const RenameForm({super.key});

  @override
  RenameFormState createState() => RenameFormState();
}

class RenameFormState extends State<RenameForm> {
  // Need double the controllers here: one set for old details, one set for new details
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _newNameCtrl = TextEditingController();
  final _manufacturerCtrl = TextEditingController();
  final _newManufacturerCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _newDescCtrl = TextEditingController();
  final _roomCtrl = TextEditingController();
  final _newRoomCtrl = TextEditingController();
  final _cabinetCtrl = TextEditingController();
  final _newCabinetCtrl = TextEditingController();

  bool _submitting = false;
  String? _error;
  Equipment? _selectedForRename;
  List<Equipment> _suggestions = [];
  Timer? _debounce;
  int _portCount = 0;
  List<Map<String, dynamic>> _portsData = [];

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _newNameCtrl.dispose();
    _manufacturerCtrl.dispose();
    _newManufacturerCtrl.dispose();
    _descCtrl.dispose();
    _newDescCtrl.dispose();
    _roomCtrl.dispose();
    _newRoomCtrl.dispose();
    _cabinetCtrl.dispose();
    _newCabinetCtrl.dispose();
    _nameCtrl.removeListener(_onNameChanged);
    _debounce?.cancel();
    super.dispose();
  }

  void resetForm() {
    _formKey.currentState?.reset();
    _nameCtrl.clear();
    _newNameCtrl.clear();
    _manufacturerCtrl.clear();
    _newManufacturerCtrl.clear();
    _descCtrl.clear();
    _newDescCtrl.clear();
    _roomCtrl.clear();
    _newRoomCtrl.clear();
    _cabinetCtrl.clear();
    _newCabinetCtrl.clear();
    if (mounted) {
      setState(() {
        _selectedForRename = null;
        _suggestions = [];
        _error = null;
        _portCount = 0;
        _portsData = [];
      });
    }
  }

  Future<void> _fetchLatestPorts(String equipmentId) async {
    try {
      final invSnap = await FirebaseFirestore.instance
          .collection('inventory_logs')
          .where('equipment_id', isEqualTo: equipmentId)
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
          _portCount = latestData['port_count'] ?? 0;
          _portsData = latestData['ports_data'] != null ? List<Map<String, dynamic>>.from(latestData['ports_data']) : [];
        });
      }
    } catch (_) {
      if (mounted) setState(() { _portCount = 0; _portsData = []; });
    }
  }

  void _onNameChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      final suggestions = await _fetchSuggestions(context, _nameCtrl.text);
      if (mounted) setState(() => _suggestions = suggestions);
    });
  }

  // Validates if changes occurred, asks for confirmation, and submits the rename request
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final String oldName = _nameCtrl.text.trim();
    final String oldManufacturer = _manufacturerCtrl.text.trim();
    final String oldRoom = _roomCtrl.text.trim();
    final String oldCab = _cabinetCtrl.text.trim();

    final String newName = _newNameCtrl.text.trim();
    final String newManufacturer = _newManufacturerCtrl.text.trim();
    final String newRoom = _newRoomCtrl.text.trim();
    final String newCab = _newCabinetCtrl.text.trim();
    
    final bool locationChanged = oldRoom != newRoom || oldCab != newCab;

    final confirmed = await _showConfirmationDialog(
      context: context,
      title: 'Rename Equipment?',
      message: 'Are you sure you want to update the equipment details?\n\n'
          'Old: $oldName ($oldManufacturer)\n'
          'New: $newName ($newManufacturer)'
          '${locationChanged ? '\n\nMoving Location:\n$oldRoom / Cabinet $oldCab  ➔  $newRoom / Cabinet $newCab' : ''}',
      confirmText: 'Update',
    );

    if (!confirmed || !mounted) return;

    if (_selectedForRename == null) {
      setState(() => _error = 'Please search and select an equipment to rename.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final res = await ApiService.renameEquipment(
        equipmentId: _selectedForRename!.id!,
        newUnitName: _newNameCtrl.text.trim(),
        newManufacturer: _newManufacturerCtrl.text.trim(),
        newDescription: _newDescCtrl.text.trim(),
        newRoom: _newRoomCtrl.text.trim(),
        newCabinet: _newCabinetCtrl.text.trim(),
      );

      if (!mounted) return;

      if (res['success'] == true) {
        AppStateService().notifyEquipmentUpdated();
        resetForm();
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Equipment renamed successfully'), backgroundColor: Color(kColorSuccess)),
        );
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Rename failed';
          _submitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Search for the equipment to rename, then enter the new values below.',
                    style: TextStyle(color: Color(kColorText2), fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  const Text('Current Values',
                      style: TextStyle(color: Color(kColorText2), fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  _field(
                    ctrl: _nameCtrl,
                    label: 'Unit Name',
                    hint: 'e.g. Switch-A1',
                  ),
                  _buildSuggestionsList(_suggestions, (eq) {
                    if (mounted) { // When a suggestion is tapped
                      _nameCtrl.removeListener(_onNameChanged); // Temporarily stop listening to prevent re-searching
                      setState(() {
                        _selectedForRename = eq;
                        _nameCtrl.text = eq.unitName;
                        _manufacturerCtrl.text = eq.manufacturer;
                        _descCtrl.text = eq.description ?? '';
                        _roomCtrl.text = eq.room;
                        _cabinetCtrl.text = eq.cabinet;
                        // Pre-fill new values for convenience
                        _newNameCtrl.text = eq.unitName;
                        _newManufacturerCtrl.text = eq.manufacturer;
                        _newDescCtrl.text = eq.description ?? '';
                        _newRoomCtrl.text = eq.room;
                        _newCabinetCtrl.text = eq.cabinet;
                        _suggestions = []; // Clear suggestions to hide the list
                        _error = null;
                      });
                      if (eq.id != null) _fetchLatestPorts(eq.id!);
                      _nameCtrl.addListener(_onNameChanged); // Start listening again
                      FocusScope.of(context).unfocus(); // Hide keyboard
                    }
                  }),
                  const SizedBox(height: 12),
                  _field(
                    ctrl: _manufacturerCtrl,
                    label: 'Manufacturer',
                    hint: 'e.g. Cisco',
                    enabled: false,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    ctrl: _descCtrl,
                    label: 'Description',
                    hint: 'Current description…',
                    enabled: false,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    ctrl: _roomCtrl,
                    label: 'Room',
                    hint: 'e.g. Server Room A',
                    enabled: false,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    ctrl: _cabinetCtrl,
                    label: 'Cabinet',
                    hint: 'e.g. 01',
                    enabled: false,
                  ),
                  const SizedBox(height: 12),
                  if (_portCount > 0) ...[
                    const Text('Port Connections', style: TextStyle(color: Color(kColorText2), fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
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
                            child: RichText(
                              text: TextSpan(children: [
                                TextSpan(text: name, style: const TextStyle(color: Color(kColorAccent), fontSize: 12, fontWeight: FontWeight.bold)),
                                if (desc.isNotEmpty) TextSpan(text: ' - $desc', style: const TextStyle(color: Color(kColorText), fontSize: 12)),
                              ]),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  const Text('New Values',
                      style: TextStyle(color: Color(kColorText2), fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  _field(
                    ctrl: _newNameCtrl,
                    label: 'New Unit Name',
                    hint: 'e.g. Switch-A2',
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    ctrl: _newManufacturerCtrl,
                    label: 'New Manufacturer',
                    hint: 'e.g. Juniper',
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    ctrl: _newDescCtrl,
                    label: 'New Description',
                    hint: 'New description…',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    ctrl: _newRoomCtrl,
                    label: 'New Room',
                    hint: 'e.g. Server Room B',
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    ctrl: _newCabinetCtrl,
                    label: 'New Cabinet',
                    hint: 'e.g. 02',
                    validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                  if (_error != null) ...[
                    _ErrorMessage(message: _error!),
                    const SizedBox(height: 16),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: _submitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.edit_outlined),
                      label: Text(_submitting ? 'Updating…' : 'Rename Equipment'),
                      onPressed: _submitting || _selectedForRename == null ? null : _submit,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- TAB 4: UPDATE INVENTORY FORM WIDGET ---

class UpdateInventoryForm extends StatefulWidget {
  const UpdateInventoryForm({super.key});

  @override
  UpdateInventoryFormState createState() => UpdateInventoryFormState();
}

class UpdateInventoryFormState extends State<UpdateInventoryForm> {
  // Core Details Controllers
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _manufacturerCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _portsCtrl = TextEditingController();

  // Dynamic Controllers lists. 
  // Used for rendering a dynamic number of text inputs based on the port count.
  int _numberOfPorts = 0;
  List<TextEditingController> _portNameControllers = [];
  List<TextEditingController> _portDescControllers = [];

  bool _submitting = false;
  String? _error;
  Equipment? _selectedForUpdate;
  List<Equipment> _suggestions = [];
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _manufacturerCtrl.dispose();
    _qtyCtrl.dispose();
    _portsCtrl.dispose();
    for (var c in _portNameControllers) { c.dispose(); }
    for (var c in _portDescControllers) { c.dispose(); }
    _nameCtrl.removeListener(_onNameChanged);
    _debounce?.cancel();
    super.dispose();
  }

  // Fetches existing ports data from Firestore so the user can easily update
  // previous descriptions rather than starting from scratch.
  Future<void> _fetchLatestInventory(String equipmentId) async {
    try {
      final invSnap = await FirebaseFirestore.instance
          .collection('inventory_logs')
          .where('equipment_id', isEqualTo: equipmentId)
          .get();

      if (invSnap.docs.isNotEmpty && mounted) {
        final docs = invSnap.docs.toList();
        if (docs.length > 1) {
          docs.sort((a, b) {
            final t1 = (a.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
            final t2 = (b.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
            return t2.compareTo(t1); // Sort Descending
          });
        }
        final latestData = docs.first.data();
        setState(() {
          _qtyCtrl.text = (latestData['quantity'] ?? 0).toString();
          _portsCtrl.text = (latestData['port_count'] ?? 0).toString();
          _updatePortFields(_portsCtrl.text);
          
          if (latestData['ports_data'] != null) {
            final portsList = List<Map<String, dynamic>>.from(latestData['ports_data']);
            for (int i = 0; i < portsList.length && i < _portNameControllers.length; i++) {
              _portNameControllers[i].text = portsList[i]['name'] ?? 'Port ${i + 1}';
              _portDescControllers[i].text = portsList[i]['description'] ?? '';
            }
          }
        });
      } else if (mounted) {
        setState(() {
          _qtyCtrl.text = '0';
          _portsCtrl.text = '0';
        });
      }
    } catch (_) {
      // Default to 0 if something goes wrong
      if (mounted) {
        setState(() { _qtyCtrl.text = '0'; _portsCtrl.text = '0'; });
        _updatePortFields('0');
      }
    }
  }

  void resetForm() {
    _formKey.currentState?.reset();
    _nameCtrl.clear();
    _manufacturerCtrl.clear();
    _qtyCtrl.clear();
    _portsCtrl.clear();
    if (mounted) {
      setState(() {
        _selectedForUpdate = null;
        _suggestions = [];
        _error = null;
          _numberOfPorts = 0;
          for (var c in _portNameControllers) { c.dispose(); }
          for (var c in _portDescControllers) { c.dispose(); }
          _portNameControllers.clear();
          _portDescControllers.clear();
      });
    }
  }

  void _onNameChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      final suggestions = await _fetchSuggestions(context, _nameCtrl.text);
      if (mounted) setState(() => _suggestions = suggestions);
    });
  }

  // Triggers dynamically when the user types in the "Number of Ports" input field.
  void _updatePortFields(String value) {
    setState(() {
      _numberOfPorts = int.tryParse(value) ?? 0;
      if (_numberOfPorts > 100) _numberOfPorts = 100; // Limit crazy inputs

      while (_portNameControllers.length < _numberOfPorts) {
        int current = _portNameControllers.length + 1;
        _portNameControllers.add(TextEditingController(text: 'Port $current'));
        _portDescControllers.add(TextEditingController());
      }

      // Intentionally avoiding removing/disposing controllers here so accidental backspaces don't delete typed text.
    });
  }

  // Triggers when the user clicks the "Add Port" button manually.
  void _addSinglePort() {
    setState(() {
      _numberOfPorts++;
      _portsCtrl.text = _numberOfPorts.toString();
      _portNameControllers.add(TextEditingController(text: 'Port $_numberOfPorts'));
      _portDescControllers.add(TextEditingController());
    });
  }

  // Triggers when the user clicks the delete trashcan icon on a specific port row.
  void _removePort(int index) {
    setState(() {
      _portNameControllers[index].dispose();
      _portDescControllers[index].dispose();
      _portNameControllers.removeAt(index);
      _portDescControllers.removeAt(index);
      _numberOfPorts--;
      _portsCtrl.text = _numberOfPorts.toString();
    });
  }

  // Submits the new quantities and port maps directly to the tracking API
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedForUpdate == null) {
      setState(() => _error = 'Please search and select an equipment to update.');
      return;
    }

    final int qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final int ports = int.tryParse(_portsCtrl.text.trim()) ?? 0;

    List<Map<String, dynamic>> portsData = [];
    for (int i = 0; i < ports; i++) {
      if (i < _portNameControllers.length) {
        portsData.add({
          'name': _portNameControllers[i].text.trim(),
          'description': _portDescControllers[i].text.trim(),
        });
      }
    }

    final confirmed = await _showConfirmationDialog(
      context: context,
      title: 'Update Inventory?',
      message: 'Update details for "${_nameCtrl.text.trim()}"?\n\n'
          'Quantity: $qty\n'
          'Ports: $ports',
      confirmText: 'Update',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final res = await ApiService.updateInventory(
        equipmentId: _selectedForUpdate!.id!,
        quantity: qty,
        portCount: ports,
        portsData: portsData,
      );

      if (!mounted) return;

      if (res['success'] == true) {
        AppStateService().notifyEquipmentUpdated();
        resetForm();
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Inventory updated successfully'), backgroundColor: Color(kColorSuccess)),
        );
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Update failed';
          _submitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Type a unit name to search for an equipment to manually update its inventory logs.',
                    style: TextStyle(color: Color(kColorText2), fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  _field(
                    ctrl: _nameCtrl,
                    label: 'Unit Name',
                    hint: 'e.g. Switch-A1',
                  ),
                  _buildSuggestionsList(_suggestions, (eq) {
                    if (mounted) {
                      _nameCtrl.removeListener(_onNameChanged);
                      setState(() {
                        _selectedForUpdate = eq;
                        _nameCtrl.text = eq.unitName;
                        _manufacturerCtrl.text = eq.manufacturer;
                        _suggestions = [];
                        _error = null;
                        _qtyCtrl.text = '...';
                        _portsCtrl.text = '...';
                      });
                      if (eq.id != null) _fetchLatestInventory(eq.id!);
                      _nameCtrl.addListener(_onNameChanged);
                      FocusScope.of(context).unfocus();
                    }
                  }),
                  const SizedBox(height: 16),
                  _field(
                    ctrl: _manufacturerCtrl,
                    label: 'Manufacturer',
                    hint: 'e.g. Cisco',
                    enabled: false,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _field(
                          ctrl: _qtyCtrl,
                          label: 'Quantity',
                          hint: '0',
                          keyboardType: TextInputType.number,
                          validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _field(
                          ctrl: _portsCtrl,
                          label: 'Number of Ports',
                          hint: '0',
                          keyboardType: TextInputType.number,
                          validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                        onChanged: _updatePortFields,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Port Configurations', style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 13)),
                      TextButton.icon(
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add Port', style: TextStyle(fontSize: 13)),
                        onPressed: _addSinglePort,
                        style: TextButton.styleFrom(foregroundColor: const Color(kColorAccent), padding: EdgeInsets.zero, minimumSize: const Size(80, 30)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_numberOfPorts > 0)
                    ...List.generate(_numberOfPorts, (index) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Port ${index + 1}', style: const TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 13)),
                                InkWell(
                                  onTap: () => _removePort(index),
                                  child: const Icon(Icons.delete_outline, color: Color(kColorError), size: 18),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _field(
                              ctrl: _portNameControllers[index],
                              label: 'Port Name',
                              hint: 'e.g. eth0',
                            ),
                            const SizedBox(height: 8),
                            _field(
                              ctrl: _portDescControllers[index],
                              label: 'Description',
                              hint: 'Where is it connected?',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_error != null) ...[
                    _ErrorMessage(message: _error!),
                    const SizedBox(height: 16),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: _submitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.update),
                      label: Text(_submitting ? 'Updating…' : 'Update Inventory'),
                      onPressed: _submitting || _selectedForUpdate == null ? null : _submit,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- HELPER FUNCTIONS & SHARED COMPONENTS ---
// These functions are used by multiple tabs in the Equipment Management screen

Future<List<Equipment>> _fetchSuggestions(BuildContext context, String query) async {
  if (query.trim().isEmpty) {
    return [];
  }
  try {
    return await ApiService.getEquipment(search: query, active: null);
  } catch (e, s) {
    debugPrint('Failed to fetch equipment suggestions for query "$query": $e\n$s');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not fetch suggestions.'), backgroundColor: Color(kColorError)),
      );
    }
    return [];
  }
}

Future<bool> _showConfirmationDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmText,
  bool isDestructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text(title, style: const TextStyle(color: Color(kColorText))),
        content: Text(message, style: const TextStyle(color: Color(kColorText2))),
        backgroundColor: const Color(kColorSurface),
        surfaceTintColor: Colors.transparent,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              confirmText,
              style: TextStyle(
                color: isDestructive ? const Color(kColorError) : const Color(kColorAccent),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

Widget _buildSuggestionsList(List<Equipment> suggestions, void Function(Equipment) onSelect) {
  if (suggestions.isEmpty) return const SizedBox.shrink();

  return Container(
    height: suggestions.length * 60.0 > 180 ? 180 : suggestions.length * 60.0,
    margin: const EdgeInsets.only(top: 4),
    decoration: BoxDecoration(
      color: const Color(kColorSurface2),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: const Color(kColorBorder)),
    ),
    child: ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: suggestions.length,
      itemBuilder: (_, i) {
        final Equipment eq = suggestions[i];
        return ListTile(
          dense: true,
          title: Text(eq.unitName, style: const TextStyle(color: Color(kColorText), fontSize: 13)),
          subtitle: Text(
            '${eq.manufacturer} • ${eq.room} / ${eq.cabinet}',
            style: const TextStyle(color: Color(kColorText2), fontSize: 11),
          ),
          onTap: () => onSelect(eq),
        );
      },
    ),
  );
}

Widget _field({
  required TextEditingController ctrl,
  required String label,
  String? hint,
  int maxLines = 1,
  bool enabled = true,
  TextInputType? keyboardType,
  String? Function(String?)? validator,
  void Function(String)? onChanged,
}) {
  return TextFormField(
    controller: ctrl,
    maxLines: maxLines,
    enabled: enabled,
    style: TextStyle(color: enabled ? const Color(kColorText) : const Color(kColorText2)),
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
    ),
    validator: validator,
    onChanged: onChanged,
  );
}

class _ErrorMessage extends StatelessWidget {
  final String message;
  const _ErrorMessage({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(kColorError).withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(kColorError).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(kColorError), size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(color: Color(kColorError), fontSize: 13))),
        ],
      ),
    );
  }
}
