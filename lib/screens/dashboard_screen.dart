import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../config/constants.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../services/app_state_service.dart';
import '../app_drawer.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // --- STATE VARIABLES ---
  // Change these to adjust default loading states or initial values
  bool _loading = true;
  bool _loadingLogs = false;
  String? _error;
  int _total = 0, _active = 0, _inactive = 0;
  
  // Lists to store the full dataset and the currently filtered dataset
  List<ActivityLog> _allLogs = [];
  List<ActivityLog> _recent = [];
  
  final _searchCtrl = TextEditingController();
  String? _selectedAction;
  String? _selectedUser;
  List<String> _recentUsers = [];
  Timer? _debounce;
  StreamSubscription? _equipmentUpdateSubscription;
  
  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    // Load all data when the screen is first initialized
    _loadAll();

    // Listen for updates across the app to reload the dashboard automatically
    _equipmentUpdateSubscription =
        AppStateService().equipmentUpdatedStream.listen((_) {
      if (mounted) {
        _loadAll();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounce?.cancel();
    _equipmentUpdateSubscription?.cancel();
    super.dispose();
  }

  // --- DATA FETCHING ---
  // Fetches both equipment statistics and activity logs from the API.
  Future<void> _loadAll() async {
    setState(() { _loading = true; _error = null; });
    try {
      // Run API requests concurrently to significantly boost loading performance
      final results = await Future.wait([
        ApiService.getEquipment(),
        ApiService.getActivityLog(limit: 300),
      ]);

      final equipment = results[0] as List<Equipment>;
      final logs = results[1] as List<ActivityLog>;

      if (mounted) {
        setState(() {
          _total    = equipment.length;
          _active   = equipment.where((e) => e.isActive).length;
          _inactive = _total - _active;
          _allLogs  = logs;
        });
        _applyFilters();
      }
    } catch (e) {
      if (mounted) {
        setState(() { _error = e.toString(); _loading = false; });
      }
    }
  }

  // --- FILTERING LOGIC ---
  // Applies search, user, action, and date filters to the local list of logs.
  // Change the logic inside the `.where(...)` functions to modify how filters behave.
  void _applyFilters() {
    setState(() => _loadingLogs = true);

    final Set<String> users = {};
    for (final log in _allLogs) {
      if (log.performedBy != null && log.performedBy!.isNotEmpty) {
        users.add(log.performedBy!);
      }
    }
    _recentUsers = users.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

      final searchQuery = _searchCtrl.text.trim().toLowerCase();
      List<ActivityLog> filtered = _allLogs;

      // 1. Apply Search Filter (matches User, Unit Name, or Brand)
      if (searchQuery.isNotEmpty) {
        filtered = filtered.where((log) {
          final matchUser = log.performedBy?.toLowerCase().contains(searchQuery) ?? false;
          final matchUnit = log.unitName?.toLowerCase().contains(searchQuery) ?? false;
          final matchManufacturer = log.manufacturer?.toLowerCase().contains(searchQuery) ?? false;
          return matchUser || matchUnit || matchManufacturer;
        }).toList();
      }

      // 2. Apply User Filter
      if (_selectedUser != null) {
        filtered = filtered.where((log) => log.performedBy == _selectedUser).toList();
      }

      // 3. Apply Action Type Filter
      // Add or remove cases here if you introduce new action types in your backend
      if (_selectedAction != null) {
        filtered = filtered.where((log) {
          switch (_selectedAction) {
          case 'added': return ['add', 'registered', 'add_room', 'add_rack', 'restore', 'retrieved', 'restore_room'].contains(log.actionType);
          case 'updated': return ['update', 'assigned', 'unassigned', 'assign_equipment', 'unassign_equipment', 'scanned'].contains(log.actionType);
          case 'renamed': return ['rename', 'renamed', 'undo_rename', 'rename_rack'].contains(log.actionType);
          case 'deleted': return ['delete', 'deleted', 'delete_room', 'delete_rack'].contains(log.actionType);
            case 'registered': return ['add', 'registered'].contains(log.actionType);
            case 'scanned': return ['scanned'].contains(log.actionType);
            case 'update': return ['update'].contains(log.actionType);
            case 'assigned': return ['assigned'].contains(log.actionType);
            case 'unassigned': return ['unassigned'].contains(log.actionType);
            case 'retrieved': return ['restore', 'retrieved'].contains(log.actionType);
            default: return true;
          }
        }).toList();
      }

      // 4. Apply Date Range Filter
      if (_fromDate != null || _toDate != null) {
        filtered = filtered.where((log) {
          if (log.performedAt == null) return false;
          final dt = log.performedAt!.toLocal();
          if (_fromDate != null && dt.isBefore(_fromDate!)) return false;
          if (_toDate != null && dt.isAfter(_toDate!.add(const Duration(days: 1)))) return false;
          return true;
        }).toList();
      }

      if (mounted) {
        setState(() {
          _recent = filtered;
          _loadingLogs = false;
          _loading = false; // Initial load is finished
        });
      }
  }

  // --- SEARCH DEBOUNCE ---
  // Delays the search execution by 500ms to avoid filtering on every single keystroke.
  void _onSearchChanged(String value) {
    setState(() {}); // Update the suffix clear icon visibility
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _applyFilters();
    });
  }

  // --- CLEAR LOGS ---
  // Prompts the user and calls the API to permanently delete all logs.
  Future<void> _clearLogs() async {
    if (_allLogs.isEmpty) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Activity Logs', style: TextStyle(color: Color(kColorText))),
        content: const Text('Are you sure you want to permanently delete all activity logs? This cannot be undone.', style: TextStyle(color: Color(kColorText2))),
        backgroundColor: const Color(kColorSurface),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(kColorError), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear Logs'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    
    if (!mounted) return;
    setState(() => _loadingLogs = true);
    try {
      final res = await ApiService.clearActivityLogs();
      if (res['success'] == true) {
        _allLogs = await ApiService.getActivityLog(limit: 300);
        _applyFilters();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Activity logs cleared successfully.'), backgroundColor: Color(kColorSuccess)));
      } else {
        if (mounted) setState(() => _loadingLogs = false);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to clear logs: ${res['error']}'), backgroundColor: const Color(kColorError)));
      }
    } catch (e) {
      if (mounted) setState(() => _loadingLogs = false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(kColorError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Main application drawer menu
      drawer: const AppDrawer(currentScreen: AppScreen.dashboard),
      appBar: AppBar(
        title: const Text('Dashboard'),
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          if (ApiService.isAdmin)
            IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(kColorError).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.delete_sweep_outlined, color: Color(kColorError), size: 20),
              ),
              tooltip: 'Clear Logs',
              onPressed: _clearLogs,
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              // Pull-to-refresh functionality
              : RefreshIndicator(
                  onRefresh: _loadAll,
                  color: const Color(kColorAccent),
                  backgroundColor: const Color(kColorSurface2),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        // System Overview Header
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('System Overview', style: TextStyle(color: Color(kColorText), fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 16),
                              _buildStatsRow(),
                            ],
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        // Filter Controls (Dropdowns & Search)
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: _buildFilters(),
                        ),
                      ),
                      SliverToBoxAdapter(
                        // Recent Activity Header & Count
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Recent Activity', style: TextStyle(color: Color(kColorText), fontSize: 18, fontWeight: FontWeight.bold)),
                              Text('${_recent.length} records', style: const TextStyle(color: Color(kColorText2), fontSize: 13, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                      ),
                      if (_loadingLogs)
                        // Loading spinner for logs
                        const SliverFillRemaining(hasScrollBody: false, child: Center(child: Padding(padding: EdgeInsets.all(32.0), child: CircularProgressIndicator())))
                      else if (_recent.isEmpty)
                        // Empty state when no logs match filters
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.history_toggle_off, size: 48, color: Color(kColorBorder)), SizedBox(height: 16), Text('No activity logs found', style: TextStyle(color: Color(kColorText2), fontSize: 16))])),
                        )
                      else
                        // The actual list of activity logs
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          sliver: SliverList(delegate: SliverChildListDelegate(_buildGroupedList())),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 40)),
                    ],
                  ),
                ),
    );
  }

  // Widget shown when the API request fails completely.
  Widget _buildError() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(kColorError).withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.error_outline, color: Color(kColorError), size: 48),
            ),
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: Color(kColorText2), fontSize: 15)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(kColorSurface2),
                foregroundColor: const Color(kColorText),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              onPressed: _loadAll,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );

  // --- GROUPING LOGS ---
  // Groups the activity logs dynamically by their performed date
  List<Widget> _buildGroupedList() {
    final List<Widget> items = [];
    String? currentLabel;
    
    for (final log in _recent) {
      final label = _getDateLabel(log.performedAt);
      if (label != currentLabel) {
        items.add(Padding(
          padding: const EdgeInsets.only(left: 4, top: 12, bottom: 8),
          child: Text(label, style: const TextStyle(color: Color(kColorAccent), fontSize: 16, fontWeight: FontWeight.bold)),
        ));
        currentLabel = label;
      }
      items.add(_buildActivityTile(log));
    }
    return items;
  }

  String _getDateLabel(DateTime? date) {
    if (date == null) return 'Unknown Date';
    try {
      final dateLocal = date.toLocal();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final logDate = DateTime(dateLocal.year, dateLocal.month, dateLocal.day);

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

  // --- UI COMPONENTS ---
  // Builds the top row containing Total, Active, and Inactive stats.
  Widget _buildStatsRow() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    
    return Row(
      children: [
        Expanded(
          child: _statCard('Total', _total, Icons.inventory_2, const Color(kColorAccent), isMobile),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCard('Active', _active, Icons.check_circle, const Color(kColorSuccess), isMobile),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _statCard('Inactive', _inactive, Icons.cancel, const Color(kColorError), isMobile),
        ),
      ],
    );
  }

  // Helper to build an individual stat card.
  // Change `color`, `icon`, or fonts here to tweak how the stats look.
  Widget _statCard(String label, int value, IconData icon, Color color, bool isMobile) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 20, 
        vertical: isMobile ? 12 : 20
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(kColorSurface),
            color.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: isMobile ? 20 : 28),
              const SizedBox(width: 4),
              Flexible(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 6 : 8, vertical: isMobile ? 2 : 4),
                  decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label, style: TextStyle(color: color, fontSize: isMobile ? 10 : 12, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value.toString(), style: TextStyle(color: const Color(kColorText), fontSize: isMobile ? 24 : 32, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  // Builds the entire filtering section (Search, Actions, Users, Dates).
  Widget _buildFilters() {
    final List<DropdownMenuItem<String>> actionItems = [];
    // Options for the Action dropdown. 
    // Modify these strings to change the text shown in the dropdown menu.
    final actionOptions = [
      const MapEntry('added', 'Added (All)'),
      const MapEntry('updated', 'Updated (All)'),
      const MapEntry('renamed', 'Renamed (All)'),
      const MapEntry('deleted', 'Deleted (All)'),
      const MapEntry('registered', 'Registered (Eq.)'),
      const MapEntry('scanned', 'Scanned (Eq.)'),
      const MapEntry('assigned', 'Assigned (Eq.)'),
      const MapEntry('unassigned', 'Unassigned (Eq.)'),
      const MapEntry('retrieved', 'Retrieved (Eq.)'),
    ];

    if (_selectedAction != null) {
      try {
        final selectedOption = actionOptions.firstWhere((o) => o.key == _selectedAction);
        actionItems.add(DropdownMenuItem(value: selectedOption.key, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(selectedOption.value))));
      } catch (_) {}
    }
    actionItems.add(const DropdownMenuItem(value: null, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('All Actions'))));
    for (final option in actionOptions) {
      if (option.key != _selectedAction) {
        actionItems.add(DropdownMenuItem(value: option.key, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(option.value))));
      }
    }

    final List<DropdownMenuItem<String>> userItems = [];
    if (_selectedUser != null) {
      userItems.add(DropdownMenuItem(value: _selectedUser, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(_selectedUser!))));
    }
    userItems.add(const DropdownMenuItem(value: null, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('All Users'))));
    for (final u in _recentUsers) {
      if (u != _selectedUser) {
        userItems.add(DropdownMenuItem(value: u, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(u))));
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        
        return Container(
          padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: isMobile ? 12 : 16),
          decoration: const BoxDecoration(
            color: Color(kColorSurface),
            border: Border(
              bottom: BorderSide(color: Color(kColorBorder)),
              top: BorderSide(color: Color(kColorBorder)),
            ),
          ),
          child: Column(
            children: [
              if (isMobile) ...[
                _buildSearchField(isMobile),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildDropdown('All Actions', _selectedAction, actionItems, (val) { setState(() => _selectedAction = val); _applyFilters(); }, isMobile)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildDropdown('All Users', _selectedUser, userItems, (val) { setState(() => _selectedUser = val); _applyFilters(); }, isMobile)),
                  ],
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(flex: 2, child: _buildSearchField(isMobile)),
                    const SizedBox(width: 12),
                    Expanded(flex: 1, child: _buildDropdown('All Actions', _selectedAction, actionItems, (val) { setState(() => _selectedAction = val); _applyFilters(); }, isMobile)),
                    const SizedBox(width: 12),
                    Expanded(flex: 1, child: _buildDropdown('All Users', _selectedUser, userItems, (val) { setState(() => _selectedUser = val); _applyFilters(); }, isMobile)),
                  ],
                ),
              ],
              SizedBox(height: isMobile ? 12 : 16),
              Row(
                children: [
                  Expanded(child: _datePicker('Start Date', _fromDate, () => _pickDate(true), isMobile)),
                  SizedBox(width: isMobile ? 8 : 12),
                  Expanded(child: _datePicker('End Date', _toDate, () => _pickDate(false), isMobile)),
                  if (_fromDate != null || _toDate != null) ...[
                    SizedBox(width: isMobile ? 8 : 12),
                    IconButton(
                      icon: Icon(Icons.clear, color: const Color(kColorError), size: isMobile ? 18 : 22),
                      tooltip: 'Clear Dates',
                      onPressed: () {
                        setState(() { _fromDate = null; _toDate = null; });
                        _applyFilters();
                      },
                    )
                  ]
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // Helper to build the search text field
  Widget _buildSearchField(bool isMobile) {
    return SizedBox(
      height: isMobile ? 44 : 48,
      child: TextField(
        controller: _searchCtrl,
        onChanged: _onSearchChanged,
        style: TextStyle(fontSize: isMobile ? 13 : 14, color: const Color(kColorText)),
        decoration: InputDecoration(
          hintText: 'Search...',
          prefixIcon: Icon(Icons.search, size: isMobile ? 16 : 18, color: const Color(kColorText2)),
          suffixIcon: _searchCtrl.text.isNotEmpty 
            ? IconButton(
                icon: Icon(Icons.clear, size: isMobile ? 16 : 18, color: const Color(kColorText2)),
                onPressed: () {
                  _searchCtrl.clear();
                  _applyFilters();
                  setState((){});
                },
              )
            : null,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          filled: true,
          fillColor: const Color(kColorSurface2),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(kColorAccent), width: 1.5)),
        ),
      ),
    );
  }

  // Helper to build the dropdown menus (Actions, Users)
  Widget _buildDropdown(String hint, String? value, List<DropdownMenuItem<String>> items, ValueChanged<String?> onChanged, bool isMobile) {
    return Container(
      height: isMobile ? 44 : 48,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(kColorSurface2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(kColorBorder)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          isExpanded: true,
          value: value,
          icon: Icon(Icons.arrow_drop_down, size: isMobile ? 16 : 20, color: const Color(kColorText2)),
          dropdownColor: const Color(kColorSurface2),
          style: TextStyle(color: const Color(kColorText), fontSize: isMobile ? 13 : 14),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  // Opens the standard Flutter date picker dialog.
  // Change `initialDate`, `firstDate`, or the `Theme` block to customize it.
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
    
    if (!mounted) return;
    setState(() {
      if (isFrom) _fromDate = picked;
      else _toDate = picked;
    });
    _applyFilters();
  }

  // Helper to display the currently selected date as a clickable button
  Widget _datePicker(String label, DateTime? dt, VoidCallback onTap, bool isMobile) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: isMobile ? 44 : 48, padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(color: const Color(kColorSurface2), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(kColorBorder))),
          child: Row(
            children: [
              Icon(Icons.calendar_today, size: isMobile ? 14 : 16, color: const Color(kColorText2)),
              const SizedBox(width: 8),
              Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(dt == null ? label : DateFormat('MM/dd/yy').format(dt), style: TextStyle(color: dt == null ? const Color(kColorText2) : const Color(kColorText), fontSize: isMobile ? 13 : 14)))),
            ],
          ),
        ),
      );

  // Builds a single row (tile) in the Activity Log list.
  // Modifying this affects how every log entry looks on the Dashboard.
  Widget _buildActivityTile(ActivityLog log) {
    final meta = _getStatusMeta(log.actionType);
    final color = meta.color;

    // Determine the main title of the log entry. Fallbacks to action names if missing.
    String titleText = log.unitName ?? '';
    if (titleText.isEmpty || titleText == 'Unknown Unit' || titleText == 'Unknown') {
      if (log.actionType.contains('room')) {
        titleText = 'Room Management';
      } else if (log.actionType.contains('rack')) {
        titleText = 'Cabinet Management';
      } else {
        titleText = meta.label;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(kColorSurface),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(kColorBorder).withOpacity(0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        onTap: () => _showActivityDetails(log),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
          child: Icon(meta.icon, color: color, size: 16),
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(titleText, style: const TextStyle(color: Color(kColorText), fontSize: 15, fontWeight: FontWeight.bold)),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    flex: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(meta.label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      log.performedBy != null ? 'by ${log.performedBy}' : '',
                      style: const TextStyle(color: Color(kColorText2), fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if ((log.actionType == 'update' || log.actionType == 'scanned') && log.details != null && !log.details!.startsWith('{'))
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(log.details!, style: const TextStyle(color: Color(kColorAccent2), fontSize: 12, fontStyle: FontStyle.italic)),
                ),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(_shortDate(log.performedAt), style: const TextStyle(color: Color(kColorText), fontSize: 12, fontWeight: FontWeight.w600))),
                if (log.performedAt != null)
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(DateFormat('MMM d, yyyy').format(log.performedAt!.toLocal()), style: const TextStyle(color: Color(kColorText2), fontSize: 10))),
              ],
            ),
            if (_buildTrailingAction(log) != null) ...[
            const SizedBox(width: 2),
              _buildTrailingAction(log)!,
            ],
          ],
        ),
      ),
    );
  }

  // Formats the time into a shorter string (e.g., "2:30 PM")
  String _shortDate(DateTime? dt) {
    if (dt == null) return '—';
    try { 
      return DateFormat('h:mm a').format(dt.toLocal());
    } catch (_) { 
      return '—'; 
    }
  }

  // --- RESTORE & UNDO ACTIONS ---
  // Retrieves a soft-deleted equipment record back to active status.
  Future<void> _restoreEquipment(ActivityLog log) async {
    if (log.equipmentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cannot restore: Missing equipment ID.')));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Retrieve Equipment?', style: TextStyle(color: Color(kColorText))),
        content: Text('Do you want to retrieve "${log.unitName}" to ${log.room} - ${log.cabinet}?\n\nThis will mark the existing equipment as active again.', style: const TextStyle(color: Color(kColorText2))),
        backgroundColor: const Color(kColorSurface),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Retrieve', style: TextStyle(color: Color(kColorSuccess), fontWeight: FontWeight.bold))),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _loadingLogs = true);
      try {
        final res = await ApiService.restoreEquipment(
          equipmentId: log.equipmentId!, 
          details: log.details,
          fallbackUnitName: log.unitName,
          fallbackManufacturer: log.manufacturer,
          fallbackRoom: log.room,
          fallbackCabinet: log.cabinet,
        );
        if (res['success'] == true) {
          AppStateService().notifyEquipmentUpdated();
          await _loadAll();
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${log.unitName} retrieved successfully.'), backgroundColor: const Color(kColorSuccess)));
        } else {
          setState(() => _loadingLogs = false);
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error']?.toString() ?? 'Failed to retrieve.'), backgroundColor: const Color(kColorError)));
        }
      } catch (e) {
        setState(() => _loadingLogs = false);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(kColorError)));
      }
    }
  }

  // Reverts an equipment rename action using the 'old_details' stored in the log.
  Future<void> _undoRename(ActivityLog log) async {
    if (log.equipmentId == null || log.details == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cannot retrieve: Missing equipment details.')));
      return;
    }
    Map<String, dynamic> oldDetails = {};
    try { oldDetails = jsonDecode(log.details!); } catch (_) { return; }
    final String oldName = oldDetails['old_unit_name']?.toString() ?? '';
    final String oldManufacturer = oldDetails['old_manufacturer']?.toString() ?? '';
    final String oldRoom = oldDetails['old_room']?.toString() ?? '';
    final String oldCabinet = oldDetails['old_cabinet']?.toString() ?? '';
    final String? oldDesc = oldDetails['old_description']?.toString();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Retrieve Previous Name?', style: TextStyle(color: Color(kColorText))),
        content: Text('Do you want to revert the equipment back to its previous details?\n\nName: $oldName\nManufacturer: $oldManufacturer\nRoom: $oldRoom\nCabinet: $oldCabinet', style: const TextStyle(color: Color(kColorText2))),
        backgroundColor: const Color(kColorSurface),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Retrieve', style: TextStyle(color: Color(kColorAccent), fontWeight: FontWeight.bold))),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _loadingLogs = true);
      try {
        final res = await ApiService.renameEquipment(equipmentId: log.equipmentId!, newUnitName: oldName, newManufacturer: oldManufacturer, newDescription: oldDesc, newRoom: oldRoom, newCabinet: oldCabinet, isUndo: true);
        if (res['success'] == true) {
          AppStateService().notifyEquipmentUpdated();
          await _loadAll();
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Previous details retrieved successfully.'), backgroundColor: Color(kColorSuccess)));
        } else {
          setState(() => _loadingLogs = false);
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error']?.toString() ?? 'Failed to retrieve details.'), backgroundColor: const Color(kColorError)));
        }
      } catch (e) {
        setState(() => _loadingLogs = false);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(kColorError)));
      }
    }
  }

  // Restores a deleted room.
  Future<void> _restoreRoom(ActivityLog log) async {
    if (log.details == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cannot retrieve: Missing room details.')));
      return;
    }
    Map<String, dynamic> details;
    try { details = jsonDecode(log.details!); } catch (_) { return; }
    final roomId = details['room_id'];
    final roomName = details['room_name'] as String?;
    if (roomId == null || roomName == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Retrieve Room?', style: TextStyle(color: Color(kColorText))),
        content: Text('This will retrieve the deleted room "$roomName".', style: const TextStyle(color: Color(kColorText2))),
        backgroundColor: const Color(kColorSurface),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Retrieve', style: TextStyle(color: Color(kColorSuccess), fontWeight: FontWeight.bold))),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _loadingLogs = true);
      try {
        final res = await ApiService.restoreRoom(roomId: roomId, roomName: roomName);
        if (res['success'] == true) {
          AppStateService().notifyEquipmentUpdated();
          await _loadAll();
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Room "$roomName" retrieved.'), backgroundColor: const Color(kColorSuccess)));
        } else {
          setState(() => _loadingLogs = false);
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed to restore room.'), backgroundColor: const Color(kColorError)));
        }
      } catch (e) {
        setState(() => _loadingLogs = false);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(kColorError)));
      }
    }
  }

  // Undoes a rack rename.
  Future<void> _undoRackRename(ActivityLog log) async {
    if (log.room == null || log.details == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cannot retrieve: Missing cabinet details.')));
      return;
    }
    Map<String, dynamic> details;
    try { details = jsonDecode(log.details!); } catch (_) { return; }
    final oldRackId = details['new_rack_id']?.toString();
    final newRackId = details['old_rack_id']?.toString();
    if (oldRackId == null || newRackId == null) return;

    List<Room> rooms = [];
    try { rooms = await ApiService.getRooms(); } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not fetch rooms to perform undo: $e')));
      return;
    }
    dynamic roomId;
    try { roomId = rooms.firstWhere((r) => r.name == log.room).id; } catch (_) {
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
      setState(() => _loadingLogs = true);
      try {
        final res = await ApiService.renameRack(roomId: roomId, oldRackId: oldRackId, newRackId: newRackId);
        if (res['success'] == true) {
          AppStateService().notifyEquipmentUpdated();
          await _loadAll();
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rack rename undone.'), backgroundColor: Color(kColorSuccess)));
        } else {
          setState(() => _loadingLogs = false);
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed to undo.'), backgroundColor: const Color(kColorError)));
        }
      } catch (e) {
        setState(() => _loadingLogs = false);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(kColorError)));
      }
    }
  }

  // Opens the detailed popup for a specific activity log.
  // Change the UI here to alter how users view detailed log information.
  void _showActivityDetails(ActivityLog log) {
    final meta = _getStatusMeta(log.actionType);
    String timeStr = log.performedAt != null ? DateFormat('MMMM d, yyyy - h:mm a').format(log.performedAt!.toLocal()) : 'Unknown Date';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(meta.icon, color: meta.color),
            const SizedBox(width: 12),
            const Expanded(child: Text('Activity Details', style: TextStyle(color: Color(kColorText), fontSize: 18))),
          ],
        ),
        content: SingleChildScrollView(
          child: SizedBox(
            width: double.maxFinite,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detailRow('Action', meta.label),
                _detailRow('Date', timeStr),
                if (log.performedBy != null) _detailRow('User', log.performedBy!),
                Builder(builder: (_) {
                  final hasEquipment = (log.unitName != null && log.unitName!.isNotEmpty && log.unitName != 'Room Management' && log.unitName != 'Cabinet Management') || (log.manufacturer != null && log.manufacturer!.isNotEmpty);
                  final hasLocation = (log.room != null && log.room!.isNotEmpty) || (log.cabinet != null && log.cabinet!.isNotEmpty);
                  final hasChanges = log.details != null && log.details!.startsWith('{');
                  final currentColor = hasChanges ? const Color(kColorSuccess) : null;
                  if (hasEquipment || hasLocation) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(color: Color(kColorBorder), height: 24),
                        Text(hasEquipment ? (hasChanges ? 'Current Equipment Details' : 'Equipment Details') : (hasChanges ? 'Current Location Details' : 'Location Details'), style: const TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        if (log.unitName != null && log.unitName!.isNotEmpty && log.unitName != 'Room Management' && log.unitName != 'Cabinet Management') _detailRow('Unit', log.unitName!, valueColor: currentColor),
                        if (log.manufacturer != null && log.manufacturer!.isNotEmpty) _detailRow('Manufacturer', log.manufacturer!, valueColor: currentColor),
                        if (log.room != null && log.room!.isNotEmpty) _detailRow('Room', log.room!, valueColor: currentColor),
                        if (log.cabinet != null && log.cabinet!.isNotEmpty) _detailRow('Cabinet', log.cabinet!, valueColor: currentColor),
                      ],
                    );
                  }
                  return const SizedBox.shrink();
                }),
                if (log.details != null && log.details!.startsWith('{')) ...[
                  Builder(builder: (_) {
                    Map<String, dynamic> oldDetails = {};
                    try { oldDetails = jsonDecode(log.details!); } catch (_) {}
                    if (oldDetails.containsKey('old_unit_name') || oldDetails.containsKey('old_manufacturer')) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Divider(color: Color(kColorBorder), height: 24),
                          const Text('Previous Details', style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 8),
                          if (oldDetails['old_unit_name'] != null && oldDetails['old_unit_name'].toString().isNotEmpty) _detailRow('Unit', oldDetails['old_unit_name'].toString(), valueColor: const Color(kColorError)),
                          if (oldDetails['old_manufacturer'] != null && oldDetails['old_manufacturer'].toString().isNotEmpty) _detailRow('Manufacturer', oldDetails['old_manufacturer'].toString(), valueColor: const Color(kColorError)),
                          if (oldDetails['old_room'] != null && oldDetails['old_room'].toString().isNotEmpty) _detailRow('Room', oldDetails['old_room'].toString(), valueColor: const Color(kColorError)),
                          if (oldDetails['old_cabinet'] != null && oldDetails['old_cabinet'].toString().isNotEmpty) _detailRow('Cabinet', oldDetails['old_cabinet'].toString(), valueColor: const Color(kColorError)),
                          if (oldDetails['old_description'] != null && oldDetails['old_description'].toString().isNotEmpty) _detailRow('Description', oldDetails['old_description'].toString(), valueColor: const Color(kColorError)),
                        ],
                      );
                    } else if (oldDetails.containsKey('old_rack_id')) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Divider(color: Color(kColorBorder), height: 24),
                          const Text('Previous Details', style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 8),
                          _detailRow('Cabinet ID', oldDetails['old_rack_id'].toString(), valueColor: const Color(kColorError)),
                        ],
                      );
                    }
                    return const SizedBox.shrink();
                  }),
                ] else if (log.details != null && log.details!.isNotEmpty) ...[
                  const Divider(color: Color(kColorBorder), height: 24),
                  const Text('Action Details', style: TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  Text(log.details!, style: const TextStyle(color: Color(kColorText), fontSize: 13)),
                ],
              ],
            ),
          ),
        ),
        backgroundColor: const Color(kColorSurface),
        actions: [
          Builder(builder: (context) {
            final callback = _getRestoreCallback(log);
            if (callback == null) return const SizedBox.shrink();

            String label = 'Retrieve Data';
            IconData icon = Icons.restore;
            Color color = const Color(kColorWarning);

            if (log.actionType.contains('delete')) {
              label = 'Retrieve';
              icon = Icons.settings_backup_restore;
              color = const Color(kColorSuccess);
            } else if (log.actionType.contains('rename')) {
              label = 'Undo';
              icon = Icons.history;
              color = const Color(kColorAccent);
            }

            return TextButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                Future.delayed(const Duration(milliseconds: 200), () {
                  if (mounted) callback();
                });
              },
              icon: Icon(icon, color: color, size: 16),
              label: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), minimumSize: Size.zero),
            );
          }),
          if (log.equipmentId != null && !log.actionType.contains('delete'))
            TextButton(
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), minimumSize: Size.zero),
              onPressed: () {
                Navigator.pop(ctx);
                _showEquipmentDetailsDialog(log.equipmentId!);
              },
              child: const Text('View Equipment', style: TextStyle(color: Color(kColorAccent), fontSize: 13)),
            ),
          TextButton(
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), minimumSize: Size.zero),
            onPressed: () => Navigator.pop(ctx), 
            child: const Text('Close', style: TextStyle(color: Color(kColorText2), fontSize: 13))
          ),
        ],
      ),
    );
  }

  // Helper to build a key-value pair row in the details popup.
  Widget _detailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text('$label:', style: const TextStyle(color: Color(kColorText2), fontSize: 13))),
          const SizedBox(width: 8),
          Expanded(flex: 5, child: Text(value, style: TextStyle(color: valueColor ?? const Color(kColorText), fontSize: 13))),
        ],
      ),
    );
  }

  // Fetches and displays the full current details of an Equipment item.
  // This is triggered by clicking "View Equipment" inside an Activity Log popup.
  Future<void> _showEquipmentDetailsDialog(String equipmentId) async {
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    try {
      final eq = await ApiService.getEquipmentById(equipmentId);
      if (!mounted) return;
      InventoryLog? invLog;
      final invSnap = await FirebaseFirestore.instance.collection('inventory_logs').where('equipment_id', isEqualTo: equipmentId).get();
      if (invSnap.docs.isNotEmpty) {
        final docs = invSnap.docs.toList();
        if (docs.length > 1) {
          docs.sort((a, b) {
            final t1 = (a.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
            final t2 = (b.data()['logged_at'] as Timestamp?)?.toDate() ?? DateTime(2000);
            return t2.compareTo(t1);
          });
        }
        if (docs.isNotEmpty) invLog = InventoryLog.fromMap(docs.first.id, docs.first.data());
      }
      if (!mounted) return;
      Navigator.pop(context); // Pop loading
      if (eq == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Equipment details not found.')));
        return;
      }
      final statusLabel = eq.isActive ? 'Active' : 'Inactive';
      final statusColor = eq.isActive ? const Color(kColorSuccess) : const Color(kColorWarning);
      final lastUpdated = eq.updatedAt != null ? DateFormat('MM/dd/yy').format(eq.updatedAt!.toLocal()) : 'N/A';
      String qrData = jsonEncode({'app_id': 'cfnm_app', 'equipment_id': eq.id, 'unit_name': eq.unitName, 'manufacturer': eq.manufacturer, 'room': eq.room, 'cabinet': eq.cabinet});
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(eq.unitName, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black, fontSize: 18), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Center(child: SizedBox(width: 200, height: 200, child: QrImageView(data: qrData, version: QrVersions.auto, backgroundColor: Colors.white))),
              const SizedBox(height: 16),
              Text('${eq.manufacturer}\n${eq.room} / ${eq.cabinet}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
              const Divider(color: Colors.black12, height: 24),
              _buildPopupRow('Description', eq.description != null && eq.description!.isNotEmpty ? eq.description! : 'N/A'),
              _buildPopupRow('Quantity', invLog?.quantity.toString() ?? '0'),
              _buildPopupRow('Ports', invLog?.portCount.toString() ?? '0'),
              _buildPopupRow('Status', statusLabel, color: statusColor),
              _buildPopupRow('Last Updated', lastUpdated),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
        ),
      );
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // Helper to build rows in the Equipment details popup.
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

  // Determines which "restore/undo" function to map to the log based on its action type.
  // Add conditions here if you add new reversible actions to the app.
  VoidCallback? _getRestoreCallback(ActivityLog log) {
    if ((log.actionType == 'delete' || log.actionType == 'deleted') && log.equipmentId != null) {
      return () => _restoreEquipment(log);
    } else if ((log.actionType == 'rename' || log.actionType == 'renamed') && log.equipmentId != null && log.details != null && log.details!.startsWith('{')) {
      return () => _undoRename(log);
    } else if (log.actionType == 'delete_room' && log.details != null && log.details!.startsWith('{')) {
      return () => _restoreRoom(log);
    } else if (log.actionType == 'rename_rack' && log.details != null && log.details!.startsWith('{')) {
      return () => _undoRackRename(log);
    }
    return null;
  }

  // Builds the trailing button (e.g., the restore icon) for the Activity Tile.
  Widget? _buildTrailingAction(ActivityLog log) {
    final callback = _getRestoreCallback(log);
    if (callback == null) return null;

    IconData icon = Icons.restore;
    Color color = const Color(kColorSuccess);
    String tooltip = 'Retrieve Data';

    if (log.actionType.contains('delete')) {
      icon = Icons.settings_backup_restore;
      tooltip = 'Retrieve Equipment';
    } else if (log.actionType.contains('rename')) {
      icon = Icons.history;
      color = const Color(kColorAccent);
      tooltip = 'Retrieve Previous Details';
    }

    return IconButton(
      icon: Icon(icon, color: color, size: 18), 
      tooltip: tooltip, 
      onPressed: callback,
      padding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(),
    );
  }

  // --- VISUAL METADATA MAPPER ---
  // Returns the associated Color, Label, and Icon based on an action's raw status string.
  // Modify this block to change how specific action types are labeled or colored in the app.
  ({Color color, String label, IconData icon}) _getStatusMeta(String status) {
    switch (status) {
      case 'add':
      case 'registered': return (color: const Color(kColorSuccess), label: 'Equipment Registered', icon: Icons.add_box);
      case 'update': return (color: const Color(kColorAccent), label: 'Equipment Updated', icon: Icons.edit);
      case 'rename':
      case 'renamed': return (color: const Color(kColorAccent), label: 'Equipment Renamed', icon: Icons.edit_note);
      case 'delete':
      case 'deleted': return (color: const Color(kColorError), label: 'Equipment Deleted', icon: Icons.delete);
      case 'restore':
      case 'retrieved': return (color: const Color(kColorSuccess), label: 'Equipment Retrieved', icon: Icons.settings_backup_restore);
      case 'undo_rename': return (color: const Color(kColorAccent), label: 'Rename Retrieved', icon: Icons.history);
      case 'add_room': return (color: const Color(kColorSuccess), label: 'Room Added', icon: Icons.meeting_room);
      case 'delete_room': return (color: const Color(kColorError), label: 'Room Deleted', icon: Icons.meeting_room_outlined);
      case 'restore_room': return (color: const Color(kColorSuccess), label: 'Room Retrieved', icon: Icons.meeting_room);
      case 'add_rack': return (color: const Color(kColorSuccess), label: 'Cabinet Added', icon: Icons.dns);
      case 'rename_rack': return (color: const Color(kColorAccent), label: 'Cabinet Renamed', icon: Icons.dns);
      case 'delete_rack': return (color: const Color(kColorError), label: 'Cabinet Deleted', icon: Icons.dns_outlined);
      case 'assigned':
      case 'assign_equipment': return (color: const Color(kColorSuccess), label: 'Assigned to Cabinet', icon: Icons.login);
      case 'unassigned':
      case 'unassign_equipment': return (color: const Color(kColorWarning), label: 'Unassigned from Cabinet', icon: Icons.logout);
      case 'scanned': return (color: const Color(kColorAccent2), label: 'Equipment Scanned/Updated', icon: Icons.qr_code_scanner);
      default: return (color: const Color(kColorText2), label: status, icon: Icons.info);
    }
  }
}
