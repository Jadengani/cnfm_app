import 'dart:io';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:file_saver/file_saver.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_models.dart';
import '../services/firestore_service.dart';

/// A service dedicated to generating, styling, and saving Excel (.xlsx) files.
/// It handles both full-database raw backups and highly stylized, filtered reports.
class ExcelExportService {
  final FirestoreService _db = FirestoreService();

  ExcelExportService();

  // --- FULL DATABASE BACKUP ---
  /// Exports all database tables to an Excel file and shares it.
  /// This acts as a complete backup tool, generating an Excel workbook with
  /// four separate sheets: Equipment, Activity Logs, Inventory Logs, and Rooms.
  Future<void> exportData({
    String? dateFrom, 
    String? dateTo, 
    String? roomName,
    String? customPrefix,
  }) async {
    final excel = Excel.createExcel();

    // Delete the default sheet 'Sheet1' to keep the file clean
    if (excel.sheets.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    await _exportEquipment(excel, roomName: roomName);
    await _exportActivityLogs(excel, dateFrom: dateFrom, dateTo: dateTo, roomName: roomName);
    await _exportInventoryLogs(excel, dateFrom: dateFrom, dateTo: dateTo, roomName: roomName); // This creates 'Inventory Logs (Raw)'
    await _exportRooms(excel, roomName: roomName);

    final fileBytes = excel.save();
    if (fileBytes == null) return;

    String fileName = customPrefix ?? 'CFNM_Export';

    if (roomName != null && roomName.isNotEmpty) {
      fileName += '_${roomName.replaceAll(RegExp(r'\s+'), '_')}';
    }

    if (dateFrom != null && dateTo != null) {
      if (dateFrom == dateTo) {
        fileName += '_${dateFrom.replaceAll('-', '')}';
      } else {
        fileName += '_${dateFrom.replaceAll('-', '')}_to_${dateTo.replaceAll('-', '')}';
      }
    } else {
      fileName += '_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}';
    }

    await FileSaver.instance.saveFile(
      name: fileName,
      bytes: Uint8List.fromList(fileBytes),
      ext: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );

    try {
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/$fileName.xlsx');
      await tempFile.writeAsBytes(fileBytes);
      
      await Share.shareXFiles([XFile(tempFile.path)], text: 'CFNM Database Export');
    } catch (e) {
      // Continue silently if share fails
    }
  }

  // --- STYLIZED REPORT EXPORT ---
  /// Exports a specific list of [InventoryLog] items to Excel.
  /// Used by the Inventory Log Screen to generate a professional, print-ready 
  /// report grouped by Room and Cabinet, complete with colored status badges.
  static Future<Uint8List?> createInventoryLogExcel(
    List<InventoryLog> logs, {
    Map<String, List<Map<String, dynamic>>>? equipmentPorts,
    DateTime? fromDate,
    DateTime? toDate,
    String? roomName,
  }) async {
    final excel = Excel.createExcel();

    // Delete the default sheet 'Sheet1'
    if (excel.sheets.containsKey('Sheet1')) {
      excel.delete('Sheet1');
    }

    final sheet = excel['Inventory Logs'];

    // --- 1. Define Professional Styles & Borders ---
    final thinBorder = Border(borderColorHex: ExcelColor.fromHexString('#FFB0B0B0'), borderStyle: BorderStyle.Thin);

    final titleStyle = CellStyle(
      bold: true,
      fontSize: 18,
      fontColorHex: ExcelColor.fromHexString('#FF1F6FEB'),
    );

    final metaStyle = CellStyle(
      italic: true,
      fontColorHex: ExcelColor.fromHexString('#FF555555'),
    );

    final headerStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#FFFFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#FF1F6FEB'), // Blue theme
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final roomHeaderStyle = CellStyle(
      bold: true,
      fontSize: 16,
      fontColorHex: ExcelColor.fromHexString('#FFFFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#FF0D1117'), // Dark BG to separate rooms
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );

    final cabinetHeaderStyle = CellStyle(
      bold: true,
      fontSize: 14,
      fontColorHex: ExcelColor.fromHexString('#FFE6EDF3'),
      backgroundColorHex: ExcelColor.fromHexString('#FF1C2333'), // Lighter Dark BG for cabinets
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
    );

    // --- 2. Write Report Headers ---
    sheet.cell(CellIndex.indexByString('A1'))
      ..value = TextCellValue('Inventory Log Report')
      ..cellStyle = titleStyle;

    String dateRangeStr = 'Date Range: ';
    if (fromDate != null && toDate != null) {
      dateRangeStr += '${DateFormat('MM/dd/yyyy').format(fromDate)} - ${DateFormat('MM/dd/yyyy').format(toDate)}';
    } else {
      dateRangeStr += 'All Time';
    }
    sheet.cell(CellIndex.indexByString('A2'))
      ..value = TextCellValue(dateRangeStr)
      ..cellStyle = metaStyle;

    sheet.cell(CellIndex.indexByString('A3'))
      ..value = TextCellValue('Room Filter: ${roomName ?? 'All Rooms'}')
      ..cellStyle = metaStyle;

    // --- 3. Group Data & Pre-calculate Column Widths ---
    final headers = [
      'Unit Name', 'Manufacturer', 'Quantity', 'Ports', 'Port Connections', 'Status', 'Date'
    ];
    List<int> columnWidths = headers.map((h) => h.length).toList();

    final Map<String, List<InventoryLog>> logsByRoom = {};
    for (final log in logs) {
      final roomKey = log.roomName?.trim();
      final key = (roomKey == null || roomKey.isEmpty) ? 'Unassigned Room' : roomKey;
      logsByRoom.putIfAbsent(key, () => []).add(log);

      // While we're here, check column widths
      String portConnections = '';
      if (equipmentPorts != null && log.equipmentId != null) {
        final ports = equipmentPorts[log.equipmentId] ?? [];
        if (ports.isNotEmpty) {
          portConnections = ports.map((p) => '${p['name'] ?? 'Port'}: ${p['description'] ?? 'No description'}').join('\n');
        }
      }

      final values = [log.unitName ?? '', log.manufacturer ?? '', log.quantity.toString(), log.portCount.toString(), portConnections, log.status ?? '', log.loggedAt?.toString() ?? ''];
      for (int i = 0; i < values.length; i++) {
        final lines = values[i].toString().split('\n');
        for (final line in lines) {
          if (line.length > columnWidths[i]) {
            columnWidths[i] = line.length;
          }
        }
      }
    }
    final sortedRooms = logsByRoom.keys.toList()..sort();

    // --- 4. Populate Data Rows (Grouped) ---
    // Iterates through every room, and then every cabinet in that room,
    // inserting section headers to clearly separate physical locations.
    int rowIndex = 6;
    for (final roomName in sortedRooms) {
      // Add Room Header
      sheet.merge(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIndex), CellIndex.indexByColumnRow(columnIndex: headers.length - 1, rowIndex: rowIndex));
      final roomHeaderCell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIndex));
      roomHeaderCell.value = TextCellValue('Room: $roomName');
      roomHeaderCell.cellStyle = roomHeaderStyle;
      rowIndex++;
      rowIndex++; // Add a blank line

      final roomLogs = logsByRoom[roomName]!;
      
      // Group by cabinet within the room
      final Map<String, List<InventoryLog>> logsByCabinet = {};
      for (final log in roomLogs) {
        final cabinetKey = log.rackSlot?.trim();
        final key = (cabinetKey == null || cabinetKey.isEmpty) ? 'Unassigned / General' : cabinetKey;
        logsByCabinet.putIfAbsent(key, () => []).add(log);
      }
      final sortedCabinets = logsByCabinet.keys.toList()..sort();

      for (final cabinetName in sortedCabinets) {
        // Add Cabinet Header
        sheet.merge(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: rowIndex), CellIndex.indexByColumnRow(columnIndex: headers.length - 1, rowIndex: rowIndex));
        final cabinetHeaderCell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: rowIndex));
        cabinetHeaderCell.value = TextCellValue('Cabinet: $cabinetName');
        cabinetHeaderCell.cellStyle = cabinetHeaderStyle;
        rowIndex++;

        // Add Data Table Headers
        for (int i = 0; i < headers.length; i++) {
          var cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: rowIndex));
          cell.value = TextCellValue(headers[i]);
          cell.cellStyle = headerStyle;
        }
        rowIndex++;

        final cabinetLogs = logsByCabinet[cabinetName]!;

        // Add Data Rows for this cabinet
        for (final log in cabinetLogs) {
          final statusStr = log.status ?? 'scanned';
          final qtyVal = IntCellValue(log.quantity);
          final portVal = IntCellValue(log.portCount);
          
          String statusLabel = statusStr.toUpperCase();
          String statusColorHex;
          
          switch (statusStr) {
            case 'add': statusLabel = 'REGISTERED'; statusColorHex = '#FF3FB950'; break;
            case 'update': case 'updated': case 'rename': statusLabel = 'UPDATED'; statusColorHex = '#FF8957E5'; break;
            case 'delete': statusLabel = 'DELETED'; statusColorHex = '#FFF85149'; break;
            case 'restore': statusLabel = 'RESTORED'; statusColorHex = '#FF3FB950'; break;
            case 'scanned': statusLabel = 'SCANNED'; statusColorHex = '#FF388BFD'; break;
            default: statusColorHex = '#FFD29922';
          }

          final isAlternate = rowIndex % 2 == 1;
          final isDeleted = statusStr == 'delete';
          final isSuccess = statusStr == 'add' || statusStr == 'restore';
          final baseBgColor = isDeleted ? '#FFFFEBE9' : (isSuccess ? '#FFE6FFED' : (isAlternate ? '#FFF6F8FA' : '#FFFFFFFF'));

          final cellStyle = CellStyle(backgroundColorHex: ExcelColor.fromHexString(baseBgColor), leftBorder: thinBorder, rightBorder: thinBorder, topBorder: thinBorder, bottomBorder: thinBorder, verticalAlign: VerticalAlign.Center);
          final rowCenterStyle = CellStyle(backgroundColorHex: ExcelColor.fromHexString(baseBgColor), horizontalAlign: HorizontalAlign.Center, verticalAlign: VerticalAlign.Center, leftBorder: thinBorder, rightBorder: thinBorder, topBorder: thinBorder, bottomBorder: thinBorder);
          final portConnStyle = CellStyle(backgroundColorHex: ExcelColor.fromHexString(baseBgColor), leftBorder: thinBorder, rightBorder: thinBorder, topBorder: thinBorder, bottomBorder: thinBorder, verticalAlign: VerticalAlign.Center, textWrapping: TextWrapping.WrapText);
          final statusStyle = CellStyle(fontColorHex: ExcelColor.fromHexString(statusColorHex), bold: true, backgroundColorHex: ExcelColor.fromHexString(baseBgColor), horizontalAlign: HorizontalAlign.Center, verticalAlign: VerticalAlign.Center, leftBorder: thinBorder, rightBorder: thinBorder, topBorder: thinBorder, bottomBorder: thinBorder);

          String dateStr = '';
          try {
            if (log.loggedAt != null) dateStr = DateFormat('MM/dd/yyyy').format(log.loggedAt!.toLocal());
          } catch (_) {}

          String portConnections = '';
          if (equipmentPorts != null && log.equipmentId != null) {
            final ports = equipmentPorts[log.equipmentId] ?? [];
            if (ports.isNotEmpty) {
              portConnections = ports.map((p) => '${p['name'] ?? 'Port'}: ${p['description'] ?? 'No description'}').join('\n');
            }
          }

          final cells = [
            TextCellValue(log.unitName ?? ''),
            TextCellValue(log.manufacturer ?? ''),
            qtyVal,
            portVal,
            TextCellValue(portConnections),
            TextCellValue(statusLabel),
            TextCellValue(dateStr),
          ];

          for (int i = 0; i < cells.length; i++) {
            var cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: rowIndex));
            cell.value = cells[i];
            if (i == 5) {
              cell.cellStyle = statusStyle;
            } else if (i == 2 || i == 3) {
              cell.cellStyle = rowCenterStyle;
            } else if (i == 4) {
              cell.cellStyle = portConnStyle;
            } else {
              cell.cellStyle = cellStyle;
            }
          }
          rowIndex++;
        }
        rowIndex++; // Add a blank line after each cabinet's data
      }
    }

    // --- 5. Apply Auto-Fit Column Widths ---
    for (int i = 0; i < columnWidths.length; i++) {
      double width = columnWidths[i].toDouble() + 4.0;
      if (width > 60) width = 60.0;
      sheet.setColumnWidth(i, width);
    }

    final fileBytes = excel.save();
    if (fileBytes == null) return null;
    
    return Uint8List.fromList(fileBytes);
  }

  // --- RAW DATA EXPORT HELPERS ---
  // These methods fetch raw data directly from Firestore and format it into flat rows.
  Future<void> _exportEquipment(Excel excel, {String? roomName}) async {
    final allEquipment = await _db.getAllEquipment();
    final data = roomName != null && roomName.isNotEmpty
        ? allEquipment.where((e) => e.room == roomName).toList()
        : allEquipment;

    final eqSnap = await FirebaseFirestore.instance.collection('equipment').get();
    final portsMap = <String, String>{};
    for (final doc in eqSnap.docs) {
      final d = doc.data();
      if (d['ports_data'] != null) {
        final pList = List<Map<String, dynamic>>.from(d['ports_data']);
        portsMap[doc.id] = pList.map((p) => '${p['name'] ?? 'Port'}: ${p['description'] ?? 'No description'}').join('\n');
      }
    }

    final headers = [
      'ID', 'Unit Name', 'Manufacturer', 'Room', 'Cabinet', 'Description',
      'Port Connections', 'Active', 'Created At'
    ];

    final rows = data.map((item) {
      return <dynamic>[
        item.id, item.unitName, item.manufacturer,
        item.room, item.cabinet, item.description ?? '',
        portsMap[item.id?.toString()] ?? '',
        item.isActive ? 1 : 0, 
        item.createdAt?.toString() ?? '',
      ];
    }).toList();

    _buildStyledSheet(
      excel, 
      sheetName: 'Equipment', 
      headers: headers, 
      data: rows,
      isDeleted: (row) => row[7] == 0, // Column index 7 is 'Active'
    );
  }

  Future<void> _exportActivityLogs(Excel excel, {String? dateFrom, String? dateTo, String? roomName}) async {
    final data = await _db.getActivityLogs(
      dateFrom: dateFrom,
      dateTo: dateTo,
      roomName: roomName,
    );

    final headers = [
      'ID', 'Equipment ID', 'Action', 'Unit Name', 'Manufacturer', 'Room',
      'Cabinet', 'Details', 'Performed By', 'Performed At'
    ];

    final rows = data.map((item) {
      return <dynamic>[
        item.id, item.equipmentId, item.actionType, 
        item.unitName ?? '', item.manufacturer ?? '', item.room ?? '',
        item.cabinet ?? '', item.details ?? '', item.performedBy ?? '',
        item.performedAt?.toString() ?? ''
      ];
    }).toList();

    _buildStyledSheet(
      excel, 
      sheetName: 'Activity Logs', 
      headers: headers, 
      data: rows,
      isDeleted: (row) => row[2] == 'delete', // Column index 2 is 'Action'
      isSuccess: (row) => row[2] == 'add' || row[2] == 'restore',
    );
  }

  Future<void> _exportInventoryLogs(Excel excel, {String? dateFrom, String? dateTo, String? roomName}) async {
    final data = await _db.getInventoryLogs(
      dateFrom: dateFrom,
      dateTo: dateTo,
      roomName: roomName,
    );

    final eqSnap = await FirebaseFirestore.instance.collection('equipment').get();
    final portsMap = <String, String>{};
    for (final doc in eqSnap.docs) {
      final d = doc.data();
      if (d['ports_data'] != null) {
        final pList = List<Map<String, dynamic>>.from(d['ports_data']);
        portsMap[doc.id] = pList.map((p) => '${p['name'] ?? 'Port'}: ${p['description'] ?? 'No description'}').join('\n');
      }
    }

    final headers = [
      'ID', 'Equipment ID', 'Unit Name', 'Manufacturer', 'Quantity', 'Room ID',
      'Rack Slot', 'Port Count', 'Port Connections', 'Logged By', 'Logged At'
    ];

    final rows = data.map((item) {
      return <dynamic>[
        item.id, item.equipmentId, item.unitName ?? '',
        item.manufacturer ?? '', item.quantity, item.roomId,
        item.rackSlot ?? '', item.portCount, portsMap[item.equipmentId?.toString()] ?? '',
        item.loggedBy ?? '',
        item.loggedAt?.toString() ?? ''
      ];
    }).toList();

    _buildStyledSheet(excel, sheetName: 'Inventory Logs (Raw)', headers: headers, data: rows);
  }

  Future<void> _exportRooms(Excel excel, {String? roomName}) async {
    final allRooms = await _db.getAllRooms();
    final data = roomName != null && roomName.isNotEmpty
        ? allRooms.where((r) => r.name == roomName).toList()
        : allRooms;

    final headers = [
      'ID', 'Name', 'Floor', 'Description', 'Slots', 'Occupied'
    ];

    final rows = data.map((item) {
      return <dynamic>[
        item.id, item.name, item.floor,
        item.description ?? '', item.slotCount, item.occupiedSlots
      ];
    }).toList();

    _buildStyledSheet(excel, sheetName: 'Rooms', headers: headers, data: rows);
  }

  // --- SHARED STYLING HELPER ---
  // A highly reusable method to build a clean, standardized data table.
  // It applies headers, borders, auto-sizing, alternating row colors (zebra striping),
  // and custom highlights for deleted/successful operations based on conditions.
  void _buildStyledSheet(
    Excel excel, {
    required String sheetName,
    required List<String> headers,
    required List<List<dynamic>> data,
    bool Function(List<dynamic> row)? isDeleted,
    bool Function(List<dynamic> row)? isSuccess,
  }) {
    final sheet = excel[sheetName];

    // --- 1. Define Styles ---
    final thinBorder = Border(borderColorHex: ExcelColor.fromHexString('#FFB0B0B0'), borderStyle: BorderStyle.Thin);
    final headerStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#FFFFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#FF1F6FEB'),
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
    );

    final titleStyle = CellStyle(
      bold: true,
      fontSize: 18,
      fontColorHex: ExcelColor.fromHexString('#FF1F6FEB'),
    );

    final metaStyle = CellStyle(
      italic: true,
      fontColorHex: ExcelColor.fromHexString('#FF555555'),
    );

    sheet.cell(CellIndex.indexByString('A1'))
      ..value = TextCellValue('$sheetName Report')
      ..cellStyle = titleStyle;

    sheet.cell(CellIndex.indexByString('A2'))
      ..value = TextCellValue('Generated on: ${DateFormat('MM/dd/yyyy h:mm a').format(DateTime.now())}')
      ..cellStyle = metaStyle;

    int headerRowIndex = 4;

    // --- 2. Headers & Column Widths ---
    List<int> columnWidths = headers.map((h) => h.length).toList();
    for (int i = 0; i < headers.length; i++) {
      var cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: headerRowIndex));
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = headerStyle;
    }

    // --- 3. Data Rows ---
    for (int i = 0; i < data.length; i++) {
      final rowData = data[i];
      final rowIndex = headerRowIndex + 1 + i;
      final isAlternate = i % 2 == 1; // 0-based for data
      
      final deleted = isDeleted != null && isDeleted(rowData);
      final success = isSuccess != null && isSuccess(rowData);
      final rowBgColor = deleted ? '#FFFFEBE9' : (success ? '#FFE6FFED' : (isAlternate ? '#FFF6F8FA' : '#FFFFFFFF'));

      CellStyle getCellStyle(HorizontalAlign hAlign, TextWrapping? wrap) {
        return CellStyle(
          backgroundColorHex: ExcelColor.fromHexString(rowBgColor),
          leftBorder: thinBorder,
          rightBorder: thinBorder,
          topBorder: thinBorder,
          bottomBorder: thinBorder,
          verticalAlign: VerticalAlign.Center,
          horizontalAlign: hAlign,
          textWrapping: wrap,
        );
      }

      for (int j = 0; j < rowData.length; j++) {
        final value = rowData[j];
        final valueStr = value?.toString() ?? '';
        final lines = valueStr.split('\n');
        for (final line in lines) {
          if (line.length > columnWidths[j]) {
            columnWidths[j] = line.length;
          }
        }

        CellValue cellValue;
        CellStyle currentStyle;

        if (value is int) {
          cellValue = IntCellValue(value);
          currentStyle = getCellStyle(HorizontalAlign.Right, null);
        } else if (value is double) {
          cellValue = DoubleCellValue(value);
          currentStyle = getCellStyle(HorizontalAlign.Right, null);
        } else {
          cellValue = TextCellValue(valueStr);
          if (valueStr.length > 60 || valueStr.contains('\n')) {
            currentStyle = getCellStyle(HorizontalAlign.Left, TextWrapping.WrapText);
            if (columnWidths[j] > 60) columnWidths[j] = 60; // Limit column width
          } else {
            currentStyle = getCellStyle(HorizontalAlign.Left, null);
          }
        }
        
        var cell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: j, rowIndex: rowIndex));
        cell.value = cellValue;
        cell.cellStyle = currentStyle;
      }
    }

    // --- 4. Apply Column Widths ---
    for (int i = 0; i < columnWidths.length; i++) {
      double width = columnWidths[i].toDouble() + 4.0;
      if (width > 60) width = 60.0;
      sheet.setColumnWidth(i, width);
    }
  }
}