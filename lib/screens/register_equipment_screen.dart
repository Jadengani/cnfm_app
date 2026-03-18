import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../config/constants.dart';
import '../models/equipment.dart';
import '../services/api_service.dart';
import '../services/app_state_service.dart';
import 'package:qr_flutter/qr_flutter.dart';

class RegisterEquipmentScreen extends StatefulWidget {
  const RegisterEquipmentScreen({super.key});

  @override
  RegisterEquipmentScreenState createState() => RegisterEquipmentScreenState();
}

class RegisterEquipmentScreenState extends State<RegisterEquipmentScreen> with TickerProviderStateMixin {
  late TabController _tabController;

  final GlobalKey<RegisterFormState> _registerKey = GlobalKey();
  final GlobalKey<DeleteFormState> _deleteKey = GlobalKey();
  final GlobalKey<RenameFormState> _renameKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(
        title: const Text('Equipment Management'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(child: Text('Register')),
            Tab(child: Text('Delete')),
            Tab(child: Text('Rename')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          RegisterForm(key: _registerKey),
          DeleteForm(key: _deleteKey),
          RenameForm(key: _renameKey),
        ],
      ),
    );
  }
}

// --- Register Form Widget ---

class RegisterForm extends StatefulWidget {
  const RegisterForm({super.key});

  @override
  RegisterFormState createState() => RegisterFormState();
}

class RegisterFormState extends State<RegisterForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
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
    _brandCtrl.dispose();
    _descCtrl.dispose();
    _roomCtrl.dispose();
    _cabinetCtrl.dispose();
    _nameCtrl.removeListener(_onRegisterNameChanged);
    super.dispose();
  }

  void _onRegisterNameChanged() {
    if (_nameCtrl.text.isNotEmpty && _appState.lastGeneratedQrData != null) {
      setState(() {
        _appState.lastGeneratedQrData = null;
      });
    }
  }

  void resetForm() {
    _formKey.currentState?.reset();
    _nameCtrl.clear();
    _brandCtrl.clear();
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final confirmed = await _showConfirmationDialog(
      context: context,
      title: 'Register Equipment?',
      message: 'Are you sure you want to register this equipment?',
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
        brand: _brandCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        room: _roomCtrl.text.trim(),
        cabinet: _cabinetCtrl.text.trim(),
        isActive: _isActive,
      );

      if (!mounted) return;

      if (res['success'] == true) {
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
          color: const Color(0xFF000000),
          emptyColor: const Color(0xFFFFFFFF),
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
                    ctrl: _brandCtrl,
                    label: 'Brand',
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

// --- Delete Form Widget ---

class DeleteForm extends StatefulWidget {
  const DeleteForm({super.key});

  @override
  DeleteFormState createState() => DeleteFormState();
}

class DeleteFormState extends State<DeleteForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _roomCtrl = TextEditingController();
  final _cabinetCtrl = TextEditingController();

  bool _submitting = false;
  String? _error;
  Equipment? _selectedForDelete;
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
    _brandCtrl.dispose();
    _roomCtrl.dispose();
    _cabinetCtrl.dispose();
    _nameCtrl.removeListener(_onNameChanged);
    _debounce?.cancel();
    super.dispose();
  }

  void resetForm() {
    _formKey.currentState?.reset();
    _nameCtrl.clear();
    _brandCtrl.clear();
    _roomCtrl.clear();
    _cabinetCtrl.clear();
    if (mounted) {
      setState(() {
        _selectedForDelete = null;
        _suggestions = [];
        _error = null;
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final confirmed = await _showConfirmationDialog(
      context: context,
      title: 'Delete Equipment?',
      message: 'This will permanently delete the equipment record:\n\n'
          '${_nameCtrl.text.trim()} (${_brandCtrl.text.trim()})\n'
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
      final res = await ApiService.deleteEquipment(equipmentId: _selectedForDelete!.id);

      if (!mounted) return;

      if (res['success'] == true) {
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
                    'Delete Equipment',
                    style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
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
                    if (mounted) {
                      setState(() {
                        _selectedForDelete = eq;
                        _nameCtrl.text = eq.unitName;
                        _brandCtrl.text = eq.brand;
                        _roomCtrl.text = eq.room;
                        _cabinetCtrl.text = eq.cabinet;
                        _suggestions = [];
                        _error = null;
                      });
                      FocusScope.of(context).unfocus();
                    }
                  }),
                  const SizedBox(height: 16),
                  _field(
                    ctrl: _brandCtrl,
                    label: 'Brand',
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

// --- Rename Form Widget ---

class RenameForm extends StatefulWidget {
  const RenameForm({super.key});

  @override
  RenameFormState createState() => RenameFormState();
}

class RenameFormState extends State<RenameForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _newNameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _newBrandCtrl = TextEditingController();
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

  @override
  void initState() {
    super.initState();
    _nameCtrl.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _newNameCtrl.dispose();
    _brandCtrl.dispose();
    _newBrandCtrl.dispose();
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
    _brandCtrl.clear();
    _newBrandCtrl.clear();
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final confirmed = await _showConfirmationDialog(
      context: context,
      title: 'Rename Equipment?',
      message: 'Are you sure you want to update the equipment details?\n\n'
          'Old: ${_nameCtrl.text.trim()} (${_brandCtrl.text.trim()})\n'
          'New: ${_newNameCtrl.text.trim()} (${_newBrandCtrl.text.trim()})',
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
        equipmentId: _selectedForRename!.id,
        newUnitName: _newNameCtrl.text.trim(),
        newBrand: _newBrandCtrl.text.trim(),
        newDescription: _newDescCtrl.text.trim(),
        newRoom: _newRoomCtrl.text.trim(),
        newCabinet: _newCabinetCtrl.text.trim(),
      );

      if (!mounted) return;

      if (res['success'] == true) {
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
                    'Rename Equipment',
                    style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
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
                    if (mounted) {
                      setState(() {
                        _selectedForRename = eq;
                        _nameCtrl.text = eq.unitName;
                        _brandCtrl.text = eq.brand;
                        _descCtrl.text = eq.description ?? '';
                        _roomCtrl.text = eq.room;
                        _cabinetCtrl.text = eq.cabinet;
                        // Pre-fill new values for convenience
                        _newNameCtrl.text = eq.unitName;
                        _newBrandCtrl.text = eq.brand;
                        _newDescCtrl.text = eq.description ?? '';
                        _newRoomCtrl.text = eq.room;
                        _newCabinetCtrl.text = eq.cabinet;
                        _suggestions = [];
                        _error = null;
                      });
                      FocusScope.of(context).unfocus();
                    }
                  }),
                  const SizedBox(height: 12),
                  _field(
                    ctrl: _brandCtrl,
                    label: 'Brand',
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
                    ctrl: _newBrandCtrl,
                    label: 'New Brand',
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

// --- Top-level Helper Functions & Widgets ---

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
            '${eq.brand} • ${eq.room} / ${eq.cabinet}',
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
  String? Function(String?)? validator,
}) {
  return TextFormField(
    controller: ctrl,
    maxLines: maxLines,
    enabled: enabled,
    style: TextStyle(color: enabled ? const Color(kColorText) : const Color(kColorText2)),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
    ),
    validator: validator,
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
