import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../config/constants.dart';
import '../models/inventory_log.dart';
import '../models/room.dart';
import '../services/api_service.dart';
import '../services/app_state_service.dart';
import '../services/excel_export_service.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:file_saver/file_saver.dart';
import 'package:intl/intl.dart';

class InventoryLogScreen extends StatefulWidget {
  const InventoryLogScreen({super.key});

  @override
  State<InventoryLogScreen> createState() => _InventoryLogScreenState();
}

class _InventoryLogScreenState extends State<InventoryLogScreen> {
  bool _loading = true;
  String? _error;
  List<InventoryLog> _logs = [];
  List<Room> _rooms = [];
  StreamSubscription? _equipmentUpdateSubscription;
  Room? _selectedRoom;
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  DateTime _from = DateTime.now().subtract(const Duration(days: 30));
  DateTime _to   = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadInitialData();

    // Listen for global equipment updates and refresh the log list.
    // This connects this screen to changes made in the Equipment Management screen.
    _equipmentUpdateSubscription = AppStateService().equipmentUpdatedStream.listen((_) {
      if (mounted) {
        _loadInitialData();
      }
    });
    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _equipmentUpdateSubscription?.cancel();
    _searchCtrl.removeListener(_onSearchChanged);
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() { _loading = true; _error = null; });
    try {
      final rooms = await ApiService.getRooms();
      if (mounted) {
        setState(() { _rooms = rooms; });
      }
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() { _error = e.toString(); _loading = false; });
      }
    }
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getInventoryLog(
        dateFrom: _fmt(_from),
        dateTo:   _fmt(_to),
      );

      // Deduplicate to keep only the most recent entry for each equipment
      final seenEquipment = <int>{};
      final deletedEquipment = <int>{};
      final restoredEquipment = <int>{};
      final deduplicatedLogs = <InventoryLog>[];
      
      for (final log in data) {
        if (log.equipmentId != null) {
          final eqId = log.equipmentId!;
          
          if (log.status == 'delete' && !restoredEquipment.contains(eqId)) {
            deletedEquipment.add(eqId);
          } else if (log.status == 'restore') {
            restoredEquipment.add(eqId);
          }

          if (!seenEquipment.contains(eqId) && !deletedEquipment.contains(eqId)) {
            if (log.status == 'scanned' || log.status == 'add') {
              seenEquipment.add(eqId);
              deduplicatedLogs.add(log);
            }
          }
        } else {
          if (log.status == 'scanned' || log.status == 'add') {
            deduplicatedLogs.add(log);
          }
        }
      }

      // Apply Room and Search filters locally AFTER deduplication
      // to prevent globally deleted items from reappearing when filtered.
      final roomFilter = _selectedRoom?.name.trim();
      final searchFilter = _searchCtrl.text.trim().toLowerCase();

      final filteredLogs = deduplicatedLogs.where((log) {
        if (roomFilter != null && (log.roomName?.trim() ?? '') != roomFilter) {
          return false;
        }
        if (searchFilter.isNotEmpty) {
          final matchName = log.unitName.toLowerCase().contains(searchFilter);
          final matchBrand = log.brand.toLowerCase().contains(searchFilter);
          if (!matchName && !matchBrand) return false;
        }
        return true;
      }).toList();

      if (mounted) {
        setState(() { _logs = filteredLogs; _loading = false; });
      }
    } catch (e) {
      if (mounted) {
        setState(() { _error = e.toString(); _loading = false; });
      }
    }
  }

  void _onSearchChanged() {
    if (_searchDebounce?.isActive ?? false) _searchDebounce!.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      // The search text has been stable for 400ms, so trigger a load.
      if (mounted) _load();
    });
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _from : _to,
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
        _from = picked;
      } else {
        _to = picked;
      }
    });
    _load();
  }

  Future<void> _exportToExcel() async {
    if (_logs.isEmpty || !mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No logs to export.')),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export to Excel', style: TextStyle(color: Color(kColorText))),
        content: const Text(
          'Do you want to export the currently filtered logs to an Excel file?',
          style: TextStyle(color: Color(kColorText2)),
        ),
        backgroundColor: const Color(kColorSurface),
        surfaceTintColor: Colors.transparent,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Export', style: TextStyle(color: Color(kColorAccent))),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Generating Excel file...')),
    );

    try {
      final fileBytes = await ExcelExportService.createInventoryLogExcel(
        _logs,
        fromDate: _from,
        toDate: _to,
        roomName: _selectedRoom?.name,
      );

      if (fileBytes != null && mounted) {
        String fileName = 'IM';
        if (_selectedRoom != null) {
          fileName += '_${_selectedRoom!.name.replaceAll(' ', '_')}';
        }

        final fromStr = DateFormat('MMddyyyy').format(_from);
        final toStr = DateFormat('MMddyyyy').format(_to);
        if (fromStr == toStr) {
          fileName += '_$fromStr';
        } else {
          fileName += '_${fromStr}_to_$toStr';
        }

        final savedPath = await FileSaver.instance.saveFile(
          name: fileName,
          bytes: fileBytes,
          ext: 'xlsx',
          mimeType: MimeType.microsoftExcel,
        );

        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File saved directly to: $savedPath'), backgroundColor: const Color(kColorSuccess)),
        );

        try {
          final tempDir = await getTemporaryDirectory();
          final tempFile = File('${tempDir.path}/$fileName.xlsx');
          await tempFile.writeAsBytes(fileBytes);

          await Share.shareXFiles(
            [XFile(tempFile.path)],
            text: 'Inventory Log Export',
          );
        } catch (e) {
          debugPrint('Error sharing file for view: $e');
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error creating Excel file.')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('An error occurred during export: $e')));
    }
  }

  Future<void> _showQrDialog(InventoryLog log) async {
    if (log.equipmentId == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final eq = await ApiService.getEquipmentById(log.equipmentId!);
      if (!mounted) return;
      Navigator.pop(context); // Pop loading

      if (eq == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Equipment details not found.')),
        );
        return;
      }

      String qrData = eq.qrData ?? '';
      if (qrData.isEmpty) {
        qrData = jsonEncode({
          'app_id': 'cfnm_app',
          'equipment_id': eq.id,
          'unit_name': eq.unitName,
          'brand': eq.brand,
          'room': eq.room,
          'cabinet': eq.cabinet,
        });
      }

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(eq.unitName, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black, fontSize: 18), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              SizedBox(
                width: 200,
                height: 200,
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              Text('${eq.brand}\n${eq.room} / ${eq.cabinet}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(
        title: const Text('Inventory Log'),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            onPressed: _exportToExcel,
            tooltip: 'Export to Excel',
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadInitialData),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _buildError()
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: _buildTable(),
                      ),
          ),
        ],
      ),
    );
  }

  ({Color color, String label}) _getStatusMeta(String status) {
    switch (status) {
      case 'add':
        return (color: const Color(kColorSuccess), label: 'Registered');
      case 'update':
      case 'rename':
        return (color: const Color(kColorPurple), label: 'Updated');
      case 'delete':
        return (color: const Color(kColorError), label: 'Deleted');
      case 'restore':
        return (color: const Color(kColorSuccess), label: 'Restored');
      case 'scanned':
        return (color: const Color(kColorAccent2), label: 'Scanned');
      default:
        // Fallback for any other status that might appear
        return (color: const Color(kColorText2), label: status);
    }
  }

  Widget _buildTable() {
    final Map<String, List<InventoryLog>> grouped = {};
    for (final log in _logs) {
      final key = (log.rackSlot == null || log.rackSlot!.trim().isEmpty)
          ? 'Unassigned / General'
          : log.rackSlot!;
      grouped.putIfAbsent(key, () => []).add(log);
    }

    if (grouped.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: const Center(child: Text('No logs found', style: TextStyle(color: Color(kColorText2)))),
          ),
        ),
      );
    }

    final sortedKeys = grouped.keys.toList()..sort();

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: sortedKeys.length,
      itemBuilder: (ctx, i) {
        final cabinet = sortedKeys[i];
        final logs = grouped[cabinet]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: const Color(kColorSurface2),
              child: Text(
                'Cabinet: $cabinet',
                style: const TextStyle(
                    color: Color(kColorAccent),
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(const Color(kColorSurface)),
                dataRowColor: WidgetStateProperty.all(const Color(kColorSurface)),
                columnSpacing: 24,
                columns: const [
                  DataColumn(label: Text('Unit Name', style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Brand', style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Qty', style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Ports', style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Status', style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold))),
                  DataColumn(label: Text('Date', style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold))),
                ],
                rows: logs.map((log) {
                  final meta = _getStatusMeta(log.status);
                  String dateStr = log.loggedAt;
                  DateTime? parsedDate;
                  try {
                    parsedDate = DateTime.parse(log.loggedAt);
                    dateStr = DateFormat('MM/dd/yyyy').format(parsedDate.toLocal());
                  } catch (_) {}

                  final isScan = log.status == 'scanned';
                  final isOverdue = parsedDate != null && DateTime.now().difference(parsedDate).inDays > 30;

                  return DataRow(
                    color: isOverdue ? WidgetStateProperty.all(const Color(kColorWarning).withOpacity(0.1)) : null,
                    cells: [
                    DataCell(
                      InkWell(
                        onTap: log.equipmentId != null ? () => _showQrDialog(log) : null,
                        child: Text(
                          log.unitName,
                          style: TextStyle(
                            color: const Color(kColorText),
                            decoration: log.equipmentId != null ? TextDecoration.underline : null,
                            decorationColor: const Color(kColorText2),
                          ),
                        ),
                      ),
                    ),
                    DataCell(Text(log.brand, style: const TextStyle(color: Color(kColorText)))),
                    DataCell(Text(isScan ? '${log.quantity}' : '-', style: const TextStyle(color: Color(kColorText)))),
                    DataCell(Text(isScan ? '${log.portCount}' : '-', style: const TextStyle(color: Color(kColorText)))),
                    DataCell(Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: meta.color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(meta.label, style: TextStyle(color: meta.color, fontSize: 11, fontWeight: FontWeight.w600)),
                    )),
                    DataCell(
                      isOverdue
                          ? Tooltip(
                              message: 'Not scanned in over 30 days',
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(dateStr, style: const TextStyle(color: Color(kColorWarning), fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.warning_amber_rounded, color: Color(kColorWarning), size: 16),
                                ],
                              ),
                            )
                          : Text(dateStr, style: const TextStyle(color: Color(kColorText))),
                    ),
                  ]);
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  Widget _buildFilterBar() => Container(
        color: const Color(kColorSurface),
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: _datePicker('From', _from, () => _pickDate(true))),
                const SizedBox(width: 12),
                Expanded(child: _datePicker('To', _to, () => _pickDate(false))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [Expanded(child: _buildRoomFilter())],
            ),
            const SizedBox(height: 10),
            _buildSearchBar(),
          ],
        ),
      );

  Widget _buildSearchBar() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _searchCtrl,
      builder: (context, value, child) {
        return TextFormField(
          controller: _searchCtrl,
          style: const TextStyle(color: Color(kColorText)),
          decoration: InputDecoration(
            hintText: 'Search by Unit Name...',
            isDense: true,
            prefixIcon: const Icon(Icons.search, size: 20, color: Color(kColorText2)),
            suffixIcon: value.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 20, color: Color(kColorText2)),
                    onPressed: () => _searchCtrl.clear(),
                  )
                : null,
          ),
        );
      },
    );
  }

  Widget _buildRoomFilter() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(kColorSurface2),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(kColorBorder)),
        ),
        child: DropdownButton<Room>(
          value: _selectedRoom,
          hint: const Text('All Rooms', style: TextStyle(color: Color(kColorText2))),
          isExpanded: true,
          underline: const SizedBox.shrink(),
          dropdownColor: const Color(kColorSurface2),
          style: const TextStyle(color: Color(kColorText)),
          items: [
            const DropdownMenuItem<Room>(value: null, child: Text('All Rooms')),
            ..._rooms.map((room) {
              return DropdownMenuItem<Room>(value: room, child: Text(room.name));
            }),
          ],
          onChanged: (Room? newValue) {
            setState(() => _selectedRoom = newValue);
            _load();
          },
        ),
      );

  Widget _datePicker(String label, DateTime dt, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(kColorSurface2),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(kColorBorder)),
          ),
          child: Row(
            children: [
              const Icon(Icons.calendar_today, size: 14, color: Color(kColorText2)),
              const SizedBox(width: 8),
              Text('$label: ${DateFormat('MM/dd/yyyy').format(dt)}',
                  style: const TextStyle(color: Color(kColorText), fontSize: 13)),
            ],
          ),
        ),
      );

  Widget _buildError() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Color(kColorError), size: 48),
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Color(kColorText2))),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
}
