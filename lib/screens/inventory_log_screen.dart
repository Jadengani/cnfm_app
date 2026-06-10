import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../config/constants.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../services/app_state_service.dart';
import '../services/excel_export_service.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:file_saver/file_saver.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../app_drawer.dart';

class InventoryLogScreen extends StatefulWidget {
  const InventoryLogScreen({super.key});

  @override
  State<InventoryLogScreen> createState() => _InventoryLogScreenState();
}

class _InventoryLogScreenState extends State<InventoryLogScreen> {
  // --- STATE VARIABLES ---
  // Controls the loading state and holds the data shown on the screen
  bool _loading = true;
  String? _error;
  List<InventoryLog> _logs = [];
  List<Room> _rooms = [];
  StreamSubscription? _equipmentUpdateSubscription;
  
  // --- FILTER VARIABLES ---
  Room? _selectedRoom;
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;
  bool _showPortsView = false;
  Map<String, List<Map<String, dynamic>>> _equipmentPorts = {};

  // By default, fetch data from the first registration date up to today.
  // These are initialized in _loadInitialData.
  DateTime? _from;
  DateTime _to = DateTime.now();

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

  // --- INITIALIZATION ---
  // Loads the list of rooms for the dropdown filter before fetching logs
  Future<void> _loadInitialData() async {
    setState(() { _loading = true; _error = null; });
    try {
      // If _from is null, this is the initial load. Set default date range.
      if (_from == null) {
        try {
          final firstEqSnap = await FirebaseFirestore.instance
              .collection('equipment')
              .orderBy('created_at', descending: false)
              .limit(1)
              .get();
          if (firstEqSnap.docs.isNotEmpty) {
            final firstEqData = firstEqSnap.docs.first.data();
            final createdAt = firstEqData['created_at'] as Timestamp?;
            _from = createdAt?.toDate();
          }
        } catch (_) {
          // Ignore if query fails, fallback will be used.
        }
        // Fallback if no equipment found or query failed
        _from ??= DateTime.now().subtract(const Duration(days: 30));
      }

      final rooms = await ApiService.getRooms();
      // Sort rooms alphabetically for a consistent order in the dropdown
      rooms.sort((a, b) => a.name.compareTo(b.name));
      if (mounted) {
        setState(() { 
          _rooms = rooms; 
          if (_selectedRoom != null) {
            try {
              _selectedRoom = _rooms.firstWhere((r) => r.id == _selectedRoom!.id);
            } catch (_) {
              _selectedRoom = null;
            }
          }
        });
      }
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() { _error = e.toString(); _loading = false; });
      }
    }
  }

  // --- MAIN DATA FETCHING ---
  // Fetches logs from API and deduplicates them to show the current inventory state
  Future<void> _load() async {
    // If _from hasn't been initialized yet (during the very first load),
    // we shouldn't proceed. _loadInitialData will call _load again once it's ready.
    if (_from == null) {
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getInventoryLog(
        dateFrom: _fmt(_from!),
        dateTo: _fmt(_to),
      );

      // Fetch all equipment ports directly from Firestore to map them easily
      // This is necessary because ports data isn't natively returned in the standard log API
      final eqSnap = await FirebaseFirestore.instance.collection('equipment').get();
      final Map<String, List<Map<String, dynamic>>> portsMap = {};
      for (var doc in eqSnap.docs) {
        final docData = doc.data();
        if (docData.containsKey('ports_data') && docData['ports_data'] != null) {
          portsMap[doc.id] = List<Map<String, dynamic>>.from(docData['ports_data']);
        }
      }

      // Force sort descending to guarantee we get the absolute latest log first
      data.sort((a, b) {
        final t1 = a.loggedAt ?? DateTime(2000);
        final t2 = b.loggedAt ?? DateTime(2000);
        return t2.compareTo(t1);
      });

      // The API should return logs sorted by date descending.
      // We'll keep only the most recent log for each unique equipment ID to show current state.
      final seenEquipment = <String>{};
      final latestLogs = <InventoryLog>[];
      
      for (final log in data) {
        if (log.equipmentId != null) {
          final eqId = log.equipmentId!;
          if (!seenEquipment.contains(eqId)) {
            seenEquipment.add(eqId);
            // If the most recent status is 'deleted', we don't show it in the current inventory.
            if (log.status != 'deleted') {
              latestLogs.add(log);
            }
          }
        } else {
          // Handle logs without an equipment ID if necessary (e.g., manual entries)
          latestLogs.add(log);
        }
      }

      // Apply Room and Search filters locally AFTER deduplication
      final roomFilter = _selectedRoom?.name.trim();
      final searchFilter = _searchCtrl.text.trim().toLowerCase();

      final filteredLogs = latestLogs.where((log) {
        if (roomFilter != null && (log.roomName?.trim() ?? '') != roomFilter) {
          return false;
        }
        if (searchFilter.isNotEmpty) {
          final matchName = log.unitName?.toLowerCase().contains(searchFilter) ?? false;
          final matchManufacturer = log.manufacturer?.toLowerCase().contains(searchFilter) ?? false;
          if (!matchName && !matchManufacturer) return false;
        }
        return true;
      }).toList();

      if (mounted) {
        setState(() { 
          _logs = filteredLogs; 
          _equipmentPorts = portsMap;
          _loading = false; 
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() { _error = e.toString(); _loading = false; });
      }
    }
  }

  // --- SEARCH DEBOUNCER ---
  // Prevents the app from filtering data on every single keystroke
  void _onSearchChanged() {
    if (_searchDebounce?.isActive ?? false) _searchDebounce!.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      // The search text has been stable for 400ms, so trigger a load.
      if (mounted) _load();
    });
  }

  // Helper to format dates for the API request
  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // --- DATE PICKER ---
  // Opens the standard Flutter date picker dialog
  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? (_from ?? DateTime.now()) : _to,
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

  // --- EXCEL EXPORT ---
  // Triggers the ExcelExportService and handles saving/sharing the generated file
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
        equipmentPorts: _equipmentPorts,
        fromDate: _from,
        toDate: _to,
        roomName: _selectedRoom?.name,
      );

      if (fileBytes != null && mounted) {
        String fileName = 'IM';
        if (_selectedRoom != null) {
          fileName += '_${_selectedRoom!.name.replaceAll(' ', '_')}';
        }

        final fromStr = DateFormat('MMddyyyy').format(_from ?? _to);
        final toStr = DateFormat('MMddyyyy').format(_to);
        if (fromStr == toStr) {
          fileName += '_$fromStr';
        } else {
          fileName += '_${fromStr}_to_$toStr';
        }

        final savedPath = await FileSaver.instance.saveFile(
          name: fileName,
          bytes: Uint8List.fromList(fileBytes),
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

  // --- QR & DETAILS DIALOG ---
  // Shows the popup with the equipment details and its QR Code when an item name is tapped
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

      List<Map<String, dynamic>> portsData = [];
      final invSnap = await FirebaseFirestore.instance
          .collection('inventory_logs')
          .where('equipment_id', isEqualTo: log.equipmentId)
          .get();
      if (invSnap.docs.isNotEmpty) {
        final docs = invSnap.docs.toList();
        docs.sort((a, b) {
          final t1 = (a.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
          final t2 = (b.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
          return t2.compareTo(t1);
        });
        final latestData = docs.first.data();
        if (latestData['ports_data'] != null) {
          portsData = List<Map<String, dynamic>>.from(latestData['ports_data']);
        }
      }

      final statusLabel = eq.isActive ? 'Active' : 'Inactive';
      final statusColor = eq.isActive ? const Color(kColorSuccess) : const Color(kColorWarning);
      final lastUpdated = eq.updatedAt != null ? DateFormat('MM/dd/yy').format(eq.updatedAt!.toLocal()) : 'N/A';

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
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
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
                    _buildPopupRow('Quantity', log.quantity.toString()),
                    _buildPopupRow('Ports', log.portCount.toString()),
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
              ),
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

  // Helper to build rows in the Equipment details popup
  Widget _buildPopupRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: const TextStyle(color: Colors.black54, fontSize: 13))),
          const SizedBox(width: 8),
          Expanded(flex: 5, child: Text(value, style: TextStyle(color: color ?? Colors.black87, fontSize: 13, fontWeight: color != null ? FontWeight.bold : FontWeight.w500))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      drawer: const AppDrawer(currentScreen: AppScreen.inventoryLog),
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

  // --- METADATA MAPPER ---
  // Returns the associated Color and Label based on an item's status
  ({Color color, String label}) _getStatusMeta(String status) {
    switch (status) {
      case 'registered':
        return (color: const Color(kColorSuccess), label: 'Registered');
      case 'retrieved':
      case 'restore': // Legacy
        return (color: const Color(kColorSuccess), label: 'Restored');
      case 'renamed':
      case 'undo_rename':
        return (color: const Color(kColorPurple), label: 'Renamed');
      case 'assigned':
        return (color: const Color(kColorPurple), label: 'Assigned');
      case 'unassigned':
        return (color: const Color(kColorWarning), label: 'Unassigned');
      case 'update':
      case 'updated':
        return (color: const Color(kColorPurple), label: 'Updated');
      case 'deleted':
        return (color: const Color(kColorError), label: 'Deleted');
      case 'scanned':
        return (color: const Color(kColorAccent2), label: 'Scanned');
      default:
        // Fallback for any other status that might appear
        return (color: const Color(kColorText2), label: status);
    }
  }

  // --- MAIN LIST VIEW ---
  // Builds the main table list, grouping items by their Cabinet (or Room + Cabinet)
  // Modify this to change the look of the data tables
  Widget _buildTable() {
    final bool allRoomsSelected = _selectedRoom == null;
    final Map<String, List<InventoryLog>> grouped = {};
    for (final log in _logs) {
      final cabinetKey = (log.rackSlot == null || log.rackSlot!.trim().isEmpty)
          ? 'Unassigned / General'
          : log.rackSlot!;

      // When all rooms are selected, we need to group by room as well to avoid cabinet name collisions.
      // We create a composite key using '||' as a separator.
      final String key;
      if (allRoomsSelected) {
        key = '${log.roomName ?? 'Unknown Room'}||$cabinetKey';
      } else {
        key = cabinetKey;
      }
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

    if (_showPortsView) {
      return _buildPortsListView(grouped, sortedKeys, allRoomsSelected);
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: sortedKeys.length,
      itemBuilder: (ctx, i) {
        final key = sortedKeys[i];
        final logs = grouped[key]!;

        String headerText;
        if (allRoomsSelected) {
          final parts = key.split('||');
          if (parts.length == 2) {
            final room = parts[0];
            final cabinet = parts[1];
            if (cabinet == 'Unassigned / General') {
              headerText = '$room (Unassigned)';
            } else {
              headerText = '$room / Cabinet: $cabinet';
            }
          } else {
            // Fallback for weird keys, though this shouldn't happen with the logic above.
            headerText = key.replaceAll('||', ' / ');
          }
        } else {
          headerText = 'Cabinet: $key';
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: const Color(kColorSurface2),
              child: Text(
                headerText,
                style: const TextStyle(
                    color: Color(kColorAccent),
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: DataTable(
                      headingRowColor: MaterialStateProperty.all(const Color(kColorSurface)),
                      dataRowColor: MaterialStateProperty.all(const Color(kColorSurface)),
                      columnSpacing: 24,
                      columns: const [
                        DataColumn(
                          label: Text('Unit Name',
                              style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold)),
                        ),
                        DataColumn(
                          label: Text('Manufacturer',
                              style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold)),
                        ),
                        DataColumn(
                          label: Text('Qty',
                              style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold)),
                        ),
                        DataColumn(
                          label: Text('Ports',
                              style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold)),
                        ),
                        DataColumn(
                          label: Text('Status',
                              style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold)),
                        ),
                        DataColumn(
                          label: Text('Date',
                              style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold)),
                        ),
                      ],
                      rows: logs.map((log) {
                        final status = log.status ?? 'scanned';
                        final meta = _getStatusMeta(status);
                        String dateStr = '';
                        DateTime? parsedDate = log.loggedAt;
                        try {
                          if (parsedDate != null) dateStr = DateFormat('MM/dd/yyyy').format(parsedDate.toLocal());
                        } catch (_) {}

                        final showQuantities = status == 'scanned' || status == 'updated';
                        final isOverdue = parsedDate != null && DateTime.now().difference(parsedDate).inDays > 30;

                        return DataRow(
                          color: isOverdue ? MaterialStateProperty.all(const Color(kColorWarning).withOpacity(0.1)) : null,
                          cells: [
                          DataCell(
                            InkWell(
                              onTap: log.equipmentId != null ? () => _showQrDialog(log) : null,
                              child: Text(
                                log.unitName ?? 'Unknown',
                                style: TextStyle(
                                  color: const Color(kColorText),
                                  decoration: log.equipmentId != null ? TextDecoration.underline : null,
                                  decorationColor: const Color(kColorText2),
                                ),
                              ),
                            ),
                          ),
                          DataCell(Text(log.manufacturer ?? '', style: const TextStyle(color: Color(kColorText)))),
                          DataCell(Text(showQuantities ? '${log.quantity}' : '-', style: const TextStyle(color: Color(kColorText)))),
                          DataCell(Text(showQuantities ? '${log.portCount}' : '-', style: const TextStyle(color: Color(kColorText)))),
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
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  // --- PORTS LIST VIEW ---
  // An alternative detailed view showing the active port connections for each device
  Widget _buildPortsListView(Map<String, List<InventoryLog>> grouped, List<String> sortedKeys, bool allRoomsSelected) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: sortedKeys.length,
      itemBuilder: (ctx, i) {
        final key = sortedKeys[i];
        final logs = grouped[key]!;

        String headerText;
        if (allRoomsSelected) {
          final parts = key.split('||');
          if (parts.length == 2) {
            final room = parts[0];
            final cabinet = parts[1];
            if (cabinet == 'Unassigned / General') {
              headerText = '$room (Unassigned)';
            } else {
              headerText = '$room / Cabinet: $cabinet';
            }
          } else {
            headerText = key.replaceAll('||', ' / ');
          }
        } else {
          headerText = 'Cabinet: $key';
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: const Color(kColorSurface2),
              child: Text(headerText, style: const TextStyle(color: Color(kColorAccent), fontWeight: FontWeight.bold, fontSize: 15)),
            ),
            const SizedBox(height: 8),
            ...logs.map((log) {
              final ports = log.equipmentId != null ? _equipmentPorts[log.equipmentId] ?? [] : [];
              final meta = _getStatusMeta(log.status ?? 'scanned');
              
              String dateStr = '';
              DateTime? parsedDate = log.loggedAt;
              try {
                if (parsedDate != null) dateStr = DateFormat('MM/dd/yyyy').format(parsedDate.toLocal());
              } catch (_) {}

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: log.equipmentId != null ? () => _showQrDialog(log) : null,
                              child: Text(log.unitName ?? 'Unknown', style: TextStyle(color: const Color(kColorText), fontSize: 16, fontWeight: FontWeight.bold, decoration: log.equipmentId != null ? TextDecoration.underline : null, decorationColor: const Color(kColorText2))),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: meta.color.withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
                            child: Text(meta.label, style: TextStyle(color: meta.color, fontSize: 11, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(log.manufacturer ?? '', style: const TextStyle(color: Color(kColorText2), fontSize: 13)),
                          Text(dateStr, style: const TextStyle(color: Color(kColorText2), fontSize: 12)),
                        ],
                      ),
                      const Divider(height: 24, color: Color(kColorBorder)),
                      const Text('Port Connections', style: TextStyle(color: Color(kColorText2), fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      if (ports.isEmpty)
                        const Text('No ports configured.', style: TextStyle(color: Color(kColorText2), fontStyle: FontStyle.italic, fontSize: 13))
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: const Color(kColorSurface2), borderRadius: BorderRadius.circular(8)),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: ports.map((p) {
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
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  // --- UI COMPONENTS (FILTERS) ---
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
              children: [
                Expanded(child: _buildRoomFilter()),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => setState(() => _showPortsView = !_showPortsView),
                  child: Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: _showPortsView ? const Color(kColorAccent).withOpacity(0.2) : const Color(kColorSurface2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _showPortsView ? const Color(kColorAccent) : const Color(kColorBorder)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.settings_ethernet, size: 18, color: _showPortsView ? const Color(kColorAccent) : const Color(kColorText2)),
                        const SizedBox(width: 8),
                        Text('Ports View', style: TextStyle(color: _showPortsView ? const Color(kColorAccent) : const Color(kColorText2), fontSize: 13, fontWeight: _showPortsView ? FontWeight.bold : FontWeight.normal)),
                      ],
                    ),
                  ),
                ),
              ],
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
        return SizedBox(
          height: 42,
          child: TextFormField(
            controller: _searchCtrl,
            textAlignVertical: TextAlignVertical.center,
            style: const TextStyle(color: Color(kColorText)),
            decoration: InputDecoration(
              hintText: 'Search by Unit Name...',
              isDense: true,
              filled: true,
              fillColor: const Color(kColorSurface2),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              prefixIcon: const Icon(Icons.search, size: 20, color: Color(kColorText2)),
              suffixIcon: IconButton(
                icon: Icon(Icons.clear, size: 20, color: value.text.isNotEmpty ? const Color(kColorText2) : Colors.transparent),
                onPressed: value.text.isNotEmpty ? () => _searchCtrl.clear() : null,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRoomFilter() {
    final List<DropdownMenuItem<Room?>> dropdownItems = [];

    // If a room is selected, add it to the top of the list.
    if (_selectedRoom != null) {
      dropdownItems.add(
        DropdownMenuItem<Room?>(
          value: _selectedRoom,
          child: Text(_selectedRoom!.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );
    }

    // Always add the 'All Rooms' option.
    dropdownItems.add(
      const DropdownMenuItem<Room?>(
        value: null,
        child: Text('All Rooms'),
      ),
    );

    // Add the rest of the rooms, excluding the one that is already selected.
    for (final room in _rooms) {
      if (_selectedRoom == null || room.id != _selectedRoom!.id) {
        dropdownItems.add(
          DropdownMenuItem<Room?>(
            value: room,
            child: Text(room.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        );
      }
    }

    return Container(
      height: 42,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(kColorSurface2),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(kColorBorder)),
      ),
      child: DropdownButton<Room?>(
        value: _selectedRoom,
        hint: const Text('All Rooms', style: TextStyle(color: Color(kColorText2))),
        isExpanded: true,
        isDense: true,
        underline: const SizedBox.shrink(),
        dropdownColor: const Color(kColorSurface2),
        style: const TextStyle(color: Color(kColorText)),
        menuMaxHeight: 300.0,
        itemHeight: kMinInteractiveDimension,
        items: dropdownItems,
        onChanged: (Room? newValue) {
          setState(() => _selectedRoom = newValue);
          _load();
        },
      ),
    );
  }

  Widget _datePicker(String label, DateTime? dt, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(kColorSurface2),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(kColorBorder)),
          ),
          child: Row(
            children: [
              const Icon(Icons.calendar_today, size: 14, color: Color(kColorText2)),
              const SizedBox(width: 8),
              Text(dt == null ? label : '$label: ${DateFormat('MM/dd/yyyy').format(dt)}',
                  style: TextStyle(color: dt == null ? const Color(kColorText2) : const Color(kColorText), fontSize: 13)),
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
