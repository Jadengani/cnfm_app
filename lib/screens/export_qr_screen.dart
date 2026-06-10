import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_saver/file_saver.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../config/constants.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../app_drawer.dart';

class ExportQrScreen extends StatefulWidget {
  const ExportQrScreen({super.key});

  @override
  State<ExportQrScreen> createState() => _ExportQrScreenState();
}

class _ExportQrScreenState extends State<ExportQrScreen> {
  // --- STATE VARIABLES ---
  // Controls the UI state (loading/exporting) and holds lists for filtering.
  bool _loading = true;
  bool _exporting = false;

  List<Equipment> _allEquipment = [];
  List<Equipment> _filteredEquipment = [];
  
  List<Room> _rooms = [];
  List<String> _availableCabinets = [];

  DateTime? _fromDate;
  DateTime? _toDate;
  Room? _selectedRoom;
  String? _selectedCabinet;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // --- DATA FETCHING ---
  // Fetches all active equipment and available rooms from the database to populate the filters.
  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      // Fetch active equipment and available rooms
      final equipment = await ApiService.getEquipment(active: true);
      final rooms = await ApiService.getRooms();
      
      if (mounted) {
        setState(() {
          _allEquipment = equipment;
          _rooms = rooms..sort((a, b) => a.name.compareTo(b.name));
          _loading = false;
        });
        _applyFilters();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading data: $e')));
      }
    }
  }

  // --- FILTERING LOGIC ---
  // Applies date range, room, and cabinet selections to the equipment list.
  void _applyFilters() {
    // Update available cabinets based on selected room
    _availableCabinets = _allEquipment
        .where((e) => _selectedRoom == null || e.room == _selectedRoom!.name)
        .map((e) => e.cabinet)
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    if (_selectedCabinet != null && !_availableCabinets.contains(_selectedCabinet)) {
      _selectedCabinet = null;
    }

    // Filter equipment list
    _filteredEquipment = _allEquipment.where((e) {
      if (_fromDate != null && e.createdAt != null && e.createdAt!.isBefore(_fromDate!)) return false;
      if (_toDate != null && e.createdAt != null && e.createdAt!.isAfter(_toDate!.add(const Duration(days: 1)))) return false;
      if (_selectedRoom != null && e.room != _selectedRoom!.name) return false;
      if (_selectedCabinet != null && e.cabinet != _selectedCabinet) return false;
      return true;
    }).toList();

    // Sort by date descending
    _filteredEquipment.sort((a, b) {
      final t1 = a.createdAt ?? DateTime(2000);
      final t2 = b.createdAt ?? DateTime(2000);
      return t2.compareTo(t1);
    });

    setState(() {});
  }

  // --- DATE PICKER ---
  // Opens the standard Flutter date picker dialog for the from/to date filters.
  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? (_fromDate ?? DateTime.now()) : (_toDate ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime(2099),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(kColorAccent),
            surface: Color(kColorSurface),
          ),
        ),
        child: child!,
      ),
    );
    
    if (picked == null) return;
    
    setState(() {
      if (isFrom) {
        _fromDate = picked;
      } else {
        _toDate = picked;
      }
    });
    _applyFilters();
  }

  // --- PDF EXPORT LOGIC ---
  // Generates a paginated PDF document with QR codes formatted for printing.
  // Modify the `pdf.addPage` layout structure if you need to adjust the printing dimensions (e.g., sticker labels).
  Future<void> _exportPdf() async {
    if (_filteredEquipment.isEmpty) return;

    setState(() => _exporting = true);

    try {
      final pdf = pw.Document();
      
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.all(32),
          header: (pw.Context context) {
            return pw.Container(
              alignment: pw.Alignment.centerRight,
              margin: const pw.EdgeInsets.only(bottom: 20),
              child: pw.Text(
                'Equipment QR Export - ${DateFormat('MMM d, yyyy').format(DateTime.now())}',
                style: const pw.TextStyle(color: PdfColors.grey, fontSize: 10),
              ),
            );
          },
          build: (pw.Context context) {
            return [
              pw.Wrap(
                spacing: 24,
                runSpacing: 32,
                alignment: pw.WrapAlignment.start,
                children: _filteredEquipment.map((eq) {
                  // Generate exact same QR payload used in InventoryLogScreen
                  final qrData = jsonEncode({
                    'app_id': 'cfnm_app',
                    'equipment_id': eq.id,
                    'unit_name': eq.unitName,
                    'manufacturer': eq.manufacturer,
                    'room': eq.room,
                    'cabinet': eq.cabinet,
                  });

                  return pw.Container(
                    width: 140,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.all(8),
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: PdfColors.grey),
                            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                          ),
                          child: pw.BarcodeWidget(
                            barcode: pw.Barcode.qrCode(),
                            data: qrData,
                            width: 110,
                            height: 110,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        pw.Text(
                          eq.unitName,
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
                          textAlign: pw.TextAlign.center,
                          maxLines: 1,
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          eq.manufacturer,
                          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
                          textAlign: pw.TextAlign.center,
                          maxLines: 1,
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          '${eq.room} / Cab ${eq.cabinet}',
                          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
                          textAlign: pw.TextAlign.center,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ];
          },
        ),
      );

      final bytes = await pdf.save();
      final fileName = 'QR_Export_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}';

      final savedPath = await FileSaver.instance.saveFile(
        name: fileName,
        bytes: bytes,
        ext: 'pdf',
        mimeType: MimeType.pdf,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF saved to: $savedPath'), backgroundColor: const Color(kColorSuccess)));
      }

      // Offer to open/share it on mobile devices
      try {
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/$fileName.pdf');
        await tempFile.writeAsBytes(bytes);
        await Share.shareXFiles([XFile(tempFile.path)], text: 'Equipment QR Codes');
      } catch (_) {}

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to generate PDF: $e'), backgroundColor: const Color(kColorError)));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  // --- MAIN UI ---
  // Displays the filter bar, the list of equipment to be exported, and the export action button.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      drawer: const AppDrawer(currentScreen: AppScreen.exportQr),
      appBar: AppBar(
        title: const Text('QR Codes Export'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          const Divider(height: 1, color: Color(kColorBorder)),
          Expanded(
            child: _loading 
                ? const Center(child: CircularProgressIndicator())
                : _filteredEquipment.isEmpty 
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: const BoxDecoration(
                                color: Color(kColorSurface),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.qr_code_scanner, size: 48, color: Color(kColorText2)),
                            ),
                            const SizedBox(height: 24),
                            const Text('No equipment matches filters', style: TextStyle(color: Color(kColorText), fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            const Text('Try adjusting your search criteria.', style: TextStyle(color: Color(kColorText2), fontSize: 14)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _filteredEquipment.length,
                        itemBuilder: (ctx, i) {
                          final eq = _filteredEquipment[i];
                          final dateStr = eq.createdAt != null ? DateFormat('MM/dd/yyyy').format(eq.createdAt!.toLocal()) : 'Unknown';
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 4,
                            shadowColor: Colors.black.withOpacity(0.4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: const Color(kColorBorder).withOpacity(0.5)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: const Color(kColorAccent).withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Icon(Icons.qr_code_2, color: Color(kColorAccent), size: 36),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(eq.unitName, style: const TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 16)),
                                        const SizedBox(height: 4),
                                        Text('${eq.manufacturer} • ${eq.room} / Cab ${eq.cabinet}', style: const TextStyle(color: Color(kColorText2), fontSize: 13)),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            const Icon(Icons.calendar_today, size: 12, color: Color(kColorText2)),
                                            const SizedBox(width: 4),
                                            Text('Registered: $dateStr', style: const TextStyle(color: Color(kColorText2), fontSize: 11)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 36), // Extra bottom padding for safe area
            decoration: BoxDecoration(
              color: const Color(kColorSurface),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: _exporting 
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
                  : const Icon(Icons.picture_as_pdf),
              label: Text(_exporting ? 'Generating PDF...' : 'Export ${_filteredEquipment.length} QR Codes to PDF'),
              onPressed: (_filteredEquipment.isEmpty || _exporting) ? null : _exportPdf,
            ),
          ),
          ),
        ],
      ),
    );
  }

  // --- UI COMPONENTS ---
  Widget _buildFilterBar() => Container(
        color: const Color(kColorSurface),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: _datePicker('From', _fromDate, () => _pickDate(true))),
                const SizedBox(width: 12),
                Expanded(child: _datePicker('To', _toDate, () => _pickDate(false))),
                if (_fromDate != null || _toDate != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.clear, color: Color(kColorError), size: 20),
                    tooltip: 'Clear Dates',
                    onPressed: () {
                      setState(() { _fromDate = null; _toDate = null; });
                      _applyFilters();
                    },
                  )
                ]
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _dropdown<Room>('All Rooms', _rooms, _selectedRoom, (r) => Text(r.name), (r) { setState(() => _selectedRoom = r); _applyFilters(); })),
                const SizedBox(width: 12),
                Expanded(child: _dropdown<String>('All Cabinets', _availableCabinets, _selectedCabinet, (c) => Text(c), (c) { setState(() => _selectedCabinet = c); _applyFilters(); })),
              ],
            ),
          ],
        ),
      );

  Widget _dropdown<T>(String hint, List<T> items, T? value, Widget Function(T) labelBuilder, void Function(T?) onChanged) {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: const Color(kColorSurface2), borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(kColorBorder))),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T?>(
          isExpanded: true, isDense: true, value: value,
          hint: Text(hint, style: const TextStyle(color: Color(kColorText2))),
          dropdownColor: const Color(kColorSurface2), 
          style: const TextStyle(color: Color(kColorText), fontSize: 13),
          items: [
            if (value != null) ...[
              DropdownMenuItem<T?>(value: value, child: labelBuilder(value)),
              DropdownMenuItem<T?>(value: null, child: Text(hint)),
              ...items.where((i) => i != value).map((e) => DropdownMenuItem<T?>(value: e, child: labelBuilder(e))),
            ] else ...[
              DropdownMenuItem<T?>(value: null, child: Text(hint)),
              ...items.map((e) => DropdownMenuItem<T?>(value: e, child: labelBuilder(e))),
            ]
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _datePicker(String label, DateTime? dt, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 42, padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: const Color(kColorSurface2), borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(kColorBorder))),
          child: Row(
            children: [
              const Icon(Icons.calendar_today, size: 14, color: Color(kColorText2)),
              const SizedBox(width: 8),
              Expanded(child: Text(dt == null ? label : DateFormat('MM/dd/yy').format(dt), style: TextStyle(color: dt == null ? const Color(kColorText2) : const Color(kColorText), fontSize: 13), overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
      );
}