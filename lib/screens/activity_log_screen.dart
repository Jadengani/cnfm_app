import 'dart:convert';
import 'package:flutter/material.dart';
import '../config/constants.dart';
import '../models/activity_log.dart';
import '../models/room.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';

class ActivityLogScreen extends StatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends State<ActivityLogScreen> {
  bool _loading = true;
  List<ActivityLog> _logs = [];
  String? _selectedAction;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() => _loading = true);
    try {
      // Fetch all recent logs, then filter locally into the 4 main groups
      final rawLogs = await ApiService.getActivityLog(
        limit: 300,
        action: null,
      );

      List<ActivityLog> filteredLogs = rawLogs;
      if (_selectedAction != null) {
        filteredLogs = rawLogs.where((log) {
          switch (_selectedAction) {
            case 'added':
              return [
                'add', 'add_room', 'add_rack', 'restore', 'restore_room'
              ].contains(log.actionType);
            case 'updated':
              return ['update', 'assign_equipment', 'unassign_equipment'].contains(log.actionType);
            case 'renamed': return ['rename', 'rename_rack'].contains(log.actionType);
            case 'deleted': return ['delete', 'delete_room', 'delete_rack'].contains(log.actionType);
            default: return true;
          }
        }).toList();
      }

      if (mounted) {
        setState(() {
          _logs = filteredLogs;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _clearLogs() async {
    if (_logs.isEmpty) return;
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Activity Log', style: TextStyle(color: Color(kColorText))),
        content: const Text('Are you sure you want to permanently delete all activity logs? This cannot be undone.', style: TextStyle(color: Color(kColorText2))),
        backgroundColor: const Color(kColorSurface),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear All', style: TextStyle(color: Color(kColorError))),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _loading = true);
      try {
        final res = await ApiService.clearActivityLogs();
        if (res['success'] == true) {
          _loadLogs();
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Activity logs cleared successfully.')));
        } else {
          setState(() => _loading = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to clear logs: ${res['error']}')));
        }
      } catch (e) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _restoreEquipment(ActivityLog log) async {
    if (log.equipmentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot restore: Missing equipment ID.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Equipment?', style: TextStyle(color: Color(kColorText))),
        content: Text(
          'Do you want to restore "${log.unitName}" to ${log.room} - ${log.cabinet}?\n\nThis will mark the existing equipment as active again.',
          style: const TextStyle(color: Color(kColorText2)),
        ),
        backgroundColor: const Color(kColorSurface),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore', style: TextStyle(color: Color(kColorSuccess), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _loading = true);
      try {
        final res = await ApiService.restoreEquipment(equipmentId: log.equipmentId!);
        if (res['success'] == true) {
          await _loadLogs();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${log.unitName} restored successfully.'),
                backgroundColor: const Color(kColorSuccess),
              ),
            );
          }
        } else {
          setState(() => _loading = false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(res['error']?.toString() ?? 'Failed to restore.'), backgroundColor: const Color(kColorError)),
            );
          }
        }
      } catch (e) {
        setState(() => _loading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: const Color(kColorError)),
          );
        }
      }
    }
  }

  Future<void> _undoRename(ActivityLog log) async {
    if (log.equipmentId == null || log.details == null) return;

    Map<String, dynamic> oldDetails = {};
    try {
      oldDetails = jsonDecode(log.details!);
    } catch (_) {
      return;
    }

    final oldName = oldDetails['old_unit_name'] ?? '';
    final oldBrand = oldDetails['old_brand'] ?? '';
    final oldRoom = oldDetails['old_room'] ?? '';
    final oldCabinet = oldDetails['old_cabinet'] ?? '';
    final oldDesc = oldDetails['old_description'];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Undo Rename?', style: TextStyle(color: Color(kColorText))),
        content: Text(
          'Do you want to revert the equipment back to its previous details?\n\n'
          'Name: $oldName\n'
          'Brand: $oldBrand\n'
          'Room: $oldRoom\n'
          'Cabinet: $oldCabinet',
          style: const TextStyle(color: Color(kColorText2)),
        ),
        backgroundColor: const Color(kColorSurface),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Undo', style: TextStyle(color: Color(kColorAccent), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _loading = true);
      try {
        final res = await ApiService.renameEquipment(
          equipmentId: log.equipmentId!,
          newUnitName: oldName,
          newBrand: oldBrand,
          newDescription: oldDesc,
          newRoom: oldRoom,
          newCabinet: oldCabinet,
        );
        if (res['success'] == true) {
          await _loadLogs();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Rename undone successfully.'), backgroundColor: Color(kColorSuccess)),
            );
          }
        } else {
          setState(() => _loading = false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(res['error']?.toString() ?? 'Failed to undo.'), backgroundColor: const Color(kColorError)),
            );
          }
        }
      } catch (e) {
        setState(() => _loading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: const Color(kColorError)),
          );
        }
      }
    }
  }

  Future<void> _restoreRoom(ActivityLog log) async {
    if (log.details == null) return;

    Map<String, dynamic> details;
    try {
      details = jsonDecode(log.details!);
    } catch (_) {
      return;
    }

    final roomId = details['room_id'] as int?;
    final roomName = details['room_name'] as String?;
    if (roomId == null || roomName == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Room?', style: TextStyle(color: Color(kColorText))),
        content: Text('This will restore the deleted room "$roomName".', style: const TextStyle(color: Color(kColorText2))),
        backgroundColor: const Color(kColorSurface),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restore', style: TextStyle(color: Color(kColorSuccess), fontWeight: FontWeight.bold))),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _loading = true);
      try {
        final res = await ApiService.restoreRoom(roomId: roomId);
        if (res['success'] == true) {
          await _loadLogs();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Room "$roomName" restored.'), backgroundColor: const Color(kColorSuccess)));
          }
        } else {
          setState(() => _loading = false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed to restore room.'), backgroundColor: const Color(kColorError)));
          }
        }
      } catch (e) {
        setState(() => _loading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(kColorError)));
        }
      }
    }
  }

  Future<void> _undoRackRename(ActivityLog log) async {
    if (log.room == null || log.details == null) return;

    Map<String, dynamic> details;
    try {
      details = jsonDecode(log.details!);
    } catch (_) {
      return;
    }

    final oldRackId = details['new_rack_id'] as String?;
    final newRackId = details['old_rack_id'] as String?;
    if (oldRackId == null || newRackId == null) return;

    List<Room> rooms = [];
    try {
      rooms = await ApiService.getRooms();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not fetch rooms to perform undo: $e')));
      return;
    }

    int? roomId;
    try {
      roomId = rooms.firstWhere((r) => r.name == log.room).id;
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not find room "${log.room}" to perform undo.')));
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Undo Rack Rename?', style: TextStyle(color: Color(kColorText))),
        content: Text('This will rename cabinet "$oldRackId" back to "$newRackId" in room ${log.room}.', style: const TextStyle(color: Color(kColorText2))),
        backgroundColor: const Color(kColorSurface),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Undo', style: TextStyle(color: Color(kColorAccent), fontWeight: FontWeight.bold))),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _loading = true);
      try {
        final res = await ApiService.renameRack(roomId: roomId, oldRackId: oldRackId, newRackId: newRackId);
        if (res['success'] == true) {
          await _loadLogs();
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rack rename undone.'), backgroundColor: Color(kColorSuccess)));
        } else {
          setState(() => _loading = false);
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed to undo.'), backgroundColor: const Color(kColorError)));
        }
      } catch (e) {
        setState(() => _loading = false);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(kColorError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Group the logs by their respective date label
    final Map<String, List<ActivityLog>> groupedLogs = {};
    for (final log in _logs) {
      final label = _getDateLabel(log.performedAt);
      groupedLogs.putIfAbsent(label, () => []).add(log);
    }
    final keys = groupedLogs.keys.toList();

    return Scaffold(
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(
        title: const Text('Activity Log'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Clear Logs',
            onPressed: _logs.isEmpty ? null : _clearLogs,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _logs.isEmpty
                    ? const Center(child: Text('No activity logs found.', style: TextStyle(color: Color(kColorText2))))
                    : RefreshIndicator(
                        onRefresh: _loadLogs,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: keys.length,
                          itemBuilder: (_, i) {
                            final dateLabel = keys[i];
                            final dayLogs = groupedLogs[dateLabel]!;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(left: 4, top: 12, bottom: 8),
                                  child: Text(dateLabel, style: const TextStyle(color: Color(kColorAccent), fontSize: 16, fontWeight: FontWeight.bold)),
                                ),
                                ...dayLogs.map((log) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _buildLogTile(log),
                                )),
                              ],
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      color: const Color(kColorSurface),
      padding: const EdgeInsets.all(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(kColorSurface2),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(kColorBorder)),
        ),
        child: DropdownButton<String>(
          value: _selectedAction,
          hint: const Text('All Activities', style: TextStyle(color: Color(kColorText2))),
          isExpanded: true,
          underline: const SizedBox.shrink(),
          dropdownColor: const Color(kColorSurface2),
          style: const TextStyle(color: Color(kColorText)),
          items: const [
            DropdownMenuItem<String>(value: null, child: Text('All Activities')),
            DropdownMenuItem<String>(value: 'added', child: Text('Added')),
            DropdownMenuItem<String>(value: 'updated', child: Text('Updated')),
            DropdownMenuItem<String>(value: 'renamed', child: Text('Renamed')),
            DropdownMenuItem<String>(value: 'deleted', child: Text('Deleted')),
          ],
          onChanged: (val) {
            setState(() => _selectedAction = val);
            _loadLogs();
          },
        ),
      ),
    );
  }

  String _getDateLabel(String isoDate) {
    try {
      final date = DateTime.parse(isoDate).toLocal();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final logDate = DateTime(date.year, date.month, date.day);

      if (logDate == today) {
        return 'Today';
      } else if (logDate == yesterday) {
        return 'Yesterday';
      } else {
        return DateFormat('MMMM d, yyyy').format(logDate);
      }
    } catch (_) {
      return 'Unknown Date';
    }
  }

  Widget _buildLogTile(ActivityLog log) {
    final meta = _getStatusMeta(log.actionType);
    String timeStr = log.performedAt;
    try {
      timeStr = DateFormat('h:mm a').format(DateTime.parse(log.performedAt).toLocal());
    } catch (_) {}

    // Give non-equipment events (like adding a room) a nice fallback title
    String titleText = log.unitName ?? '';
    if (titleText.isEmpty || titleText == 'Unknown Unit') {
      if (log.actionType.contains('room')) {
        titleText = 'Room Management';
      } else if (log.actionType.contains('rack')) {
        titleText = 'Cabinet Management';
      } else {
        titleText = meta.label;
      }
    }

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: meta.color.withOpacity(0.2),
          child: Icon(meta.icon, color: meta.color, size: 20),
        ),
        title: Text(titleText, style: const TextStyle(color: Color(kColorText))),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${meta.label} • $timeStr', style: const TextStyle(color: Color(kColorText2), fontSize: 12)),
            if (log.performedBy != null)
              Text('By: ${log.performedBy}', style: const TextStyle(color: Color(kColorText2), fontSize: 12)),
          ],
        ),
        trailing: _buildTrailingAction(log),
      ),
    );
  }

  Widget? _buildTrailingAction(ActivityLog log) {
    if (log.actionType == 'delete' && log.equipmentId != null) {
      return IconButton(
        icon: const Icon(Icons.restore, color: Color(kColorSuccess)),
        tooltip: 'Restore Equipment',
        onPressed: () => _restoreEquipment(log),
      );
    } else if (log.actionType == 'rename' && log.equipmentId != null && log.details != null && log.details!.startsWith('{')) {
      return IconButton(
        icon: const Icon(Icons.undo, color: Color(kColorAccent)),
        tooltip: 'Undo Rename',
        onPressed: () => _undoRename(log),
      );
    } else if (log.actionType == 'delete_room' &&
        log.details != null &&
        log.details!.startsWith('{')) {
      return IconButton(
        icon: const Icon(Icons.restore, color: Color(kColorSuccess)),
        tooltip: 'Restore Room',
        onPressed: () => _restoreRoom(log),
      );
    } else if (log.actionType == 'rename_rack' &&
        log.details != null &&
        log.details!.startsWith('{')) {
      return IconButton(
        icon: const Icon(Icons.undo, color: Color(kColorAccent)),
        tooltip: 'Undo Rack Rename',
        onPressed: () => _undoRackRename(log),
      );
    }
    return null;
  }

  ({Color color, String label, IconData icon}) _getStatusMeta(String status) {
    switch (status) {
      case 'add':
        return (color: const Color(kColorSuccess), label: 'Equipment Registered', icon: Icons.add_box);
      case 'update':
        return (color: const Color(kColorAccent), label: 'Equipment Updated', icon: Icons.edit);
      case 'rename':
        return (color: const Color(kColorAccent), label: 'Equipment Renamed', icon: Icons.edit_note);
      case 'delete':
        return (color: const Color(kColorError), label: 'Equipment Deleted', icon: Icons.delete);
      case 'restore':
        return (color: const Color(kColorSuccess), label: 'Equipment Restored', icon: Icons.restore);
      case 'add_room':
        return (color: const Color(kColorSuccess), label: 'Room Added', icon: Icons.meeting_room);
      case 'delete_room':
        return (color: const Color(kColorError), label: 'Room Deleted', icon: Icons.meeting_room_outlined);
      case 'restore_room':
        return (color: const Color(kColorSuccess), label: 'Room Restored', icon: Icons.meeting_room);
      case 'add_rack':
        return (color: const Color(kColorSuccess), label: 'Cabinet Added', icon: Icons.dns);
      case 'rename_rack':
        return (color: const Color(kColorAccent), label: 'Cabinet Renamed', icon: Icons.dns);
      case 'delete_rack':
        return (color: const Color(kColorError), label: 'Cabinet Deleted', icon: Icons.dns_outlined);
      case 'assign_equipment':
        return (color: const Color(kColorSuccess), label: 'Assigned to Cabinet', icon: Icons.login);
      case 'unassign_equipment':
        return (color: const Color(kColorWarning), label: 'Unassigned from Cabinet', icon: Icons.logout);
      default:
        return (color: const Color(kColorText2), label: status, icon: Icons.info);
    }
  }
}