import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config/constants.dart';
import '../models/activity_log.dart';
import '../services/api_service.dart';
import 'activity_log_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  String? _error;
  int _total = 0, _active = 0, _inactive = 0;
  List<ActivityLog> _recent = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final equipment = await ApiService.getEquipment();
      // Fetch a high limit of logs to ensure we capture all of today's activity
      final rawActivity = await ApiService.getActivityLog(limit: 5000);
      
      final now = DateTime.now();
      final todayActivity = rawActivity.where((log) {
        try {
          final date = DateTime.parse(log.performedAt).toLocal();
          return date.year == now.year && date.month == now.month && date.day == now.day;
        } catch (_) {
          return false;
        }
      }).toList();

      if (mounted) {
        setState(() {
          _total    = equipment.length;
          _active   = equipment.where((e) => e.isActive).length;
          _inactive = _total - _active;
          _recent   = todayActivity;
          _loading  = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() { _error = e.toString(); _loading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildStatsRow(),
                      const SizedBox(height: 24),
                      const Text('All Activities (Today)',
                          style: TextStyle(
                              color: Color(kColorText),
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                      const SizedBox(height: 12),
                      ..._recent.map(_buildActivityTile),
                      if (_recent.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Text('No activity yet',
                                style: TextStyle(color: Color(kColorText2))),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }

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

  Widget _buildStatsRow() => Row(
        children: [
          Expanded(child: _statCard('Total', _total, Icons.inventory_2, const Color(kColorAccent))),
          const SizedBox(width: 12),
          Expanded(child: _statCard('Active', _active, Icons.check_circle, const Color(kColorSuccess))),
          const SizedBox(width: 12),
          Expanded(child: _statCard('Inactive', _inactive, Icons.cancel, const Color(kColorError))),
        ],
      );

  Widget _statCard(String label, int value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(value.toString(),
                style: const TextStyle(
                    color: Color(kColorText),
                    fontSize: 28,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: Color(kColorText2), fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityTile(ActivityLog log) {
    final color = _actionColor(log.actionType);

    String titleText = log.unitName ?? '';
    if (titleText.isEmpty || titleText == 'Unknown Unit' || titleText == 'Unknown') {
      if (log.actionType.contains('room')) {
        titleText = 'Room Management';
      } else if (log.actionType.contains('rack')) {
        titleText = 'Cabinet Management';
      } else {
        titleText = log.actionType.toUpperCase();
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ActivityLogScreen()),
          );
        },
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.15),
          child: Icon(_actionIcon(log.actionType), color: color, size: 18),
        ),
        title: Text(titleText,
            style: const TextStyle(color: Color(kColorText), fontSize: 14)),
        subtitle: Text(log.actionType.toUpperCase(),
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
        trailing: Text(_shortDate(log.performedAt),
            style: const TextStyle(color: Color(kColorText2), fontSize: 11)),
      ),
    );
  }

  Color _actionColor(String action) {
    if (action.contains('add') || action.contains('assign') || action.contains('restore')) return const Color(kColorSuccess);
    if (action.contains('delete')) return const Color(kColorError);
    if (action.contains('update') || action.contains('rename')) return const Color(kColorAccent);
    return const Color(kColorWarning);
  }

  IconData _actionIcon(String action) {
    if (action.contains('add')) return Icons.add_circle_outline;
    if (action.contains('restore')) return Icons.restore;
    if (action.contains('delete')) return Icons.delete_outline;
    if (action.contains('update')) return Icons.edit_outlined;
    if (action.contains('assign')) return Icons.login;
    return Icons.drive_file_rename_outline;
  }

  String _shortDate(String? dt) {
    if (dt == null || dt.isEmpty) return '—';
    try { 
      final date = DateTime.parse(dt).toLocal();
      return DateFormat('h:mm a').format(date);
    } catch (_) { 
      return dt; 
    }
  }
}
