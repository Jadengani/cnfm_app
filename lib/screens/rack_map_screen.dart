import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../config/constants.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../services/app_state_service.dart';
import '../app_drawer.dart';

class RackMapScreen extends StatefulWidget {
  const RackMapScreen({super.key});

  @override
  State<RackMapScreen> createState() => _RackMapScreenState();
}

class _RackMapScreenState extends State<RackMapScreen> {
  // --- STATE VARIABLES ---
  // Manage rooms, selected room, rack data, and loading states.
  List<Room> _rooms = [];
  Room? _selectedRoom;
  bool _loadingRooms = true;
  bool _loadingRack  = false;
  Map<String, List<RackSlot>> _racks = {};
  StreamSubscription? _updateSubscription;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  bool _selectionMode = false;
  final Set<String> _selectedRacks = {};

  @override
  void initState() {
    super.initState();
    _loadRooms();
    _updateSubscription = AppStateService().equipmentUpdatedStream.listen((_) {
      if (mounted) _loadRooms();
    });
    _searchCtrl.addListener(() {
      if (mounted) {
        setState(() => _searchQuery = _searchCtrl.text.toLowerCase().trim());
      }
    });
  }

  @override
  void dispose() {
    _updateSubscription?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // --- DATA FETCHING ---
  // Loads the list of rooms from the backend and initializes the first room.
  Future<void> _loadRooms({dynamic selectId}) async {
    setState(() => _loadingRooms = true);
    try {
      final rooms = await ApiService.getRooms();
      // Sort rooms alphabetically by name case-insensitively
      rooms.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (!mounted) return;
      setState(() {
        _rooms       = rooms;
        _loadingRooms = false;
        
        Room? next;
        if (selectId != null) {
          try { next = rooms.firstWhere((r) => r.id == selectId.toString()); } catch (_) {}
        }
        if (next == null && _selectedRoom != null) {
          try { next = rooms.firstWhere((r) => r.id == _selectedRoom!.id); } catch (_) {}
        }

        _selectedRoom = next;
        _loadRackMap(_selectedRoom?.id);
      });
    } catch (_) {
      if (mounted) setState(() => _loadingRooms = false);
    }
  }

  // Fetches the specific rack and slot layouts for the currently selected room.
  // This populates the visual map of all cabinets.
  Future<void> _loadRackMap([dynamic roomId]) async {
    setState(() { _loadingRack = true; _racks = {}; });
    try {
      final json = await ApiService.getRackMap(roomId);
      if (!mounted) return;
      if (json['success'] == true) {
        final slotsData = json['data'] as List<dynamic>? ?? [];
        final parsed = <String, List<RackSlot>>{};
        for (final slotJson in slotsData) {
          final map = slotJson as Map<String, dynamic>;
          final slot = RackSlot.fromMap(map['id']?.toString() ?? '', map);
          
          String groupKey = slot.rackId;
          if (roomId == null) {
            // Prefix the cabinet ID with the room name so it doesn't merge racks named "01" from different rooms
            final rId = map['room_id']?.toString() ?? '';
            final roomName = _rooms.firstWhere((r) => r.id == rId, orElse: () => Room(id: rId, name: 'Unknown Room', floor: '')).name;
            groupKey = '$roomName / ${slot.rackId}';
          }
          
          parsed.putIfAbsent(groupKey, () => []).add(slot);
        }
        setState(() { _racks = parsed; _loadingRack = false; });
      } else {
        setState(() => _loadingRack = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loadingRack = false);
    }
  }

  // --- MULTI-DELETE RACKS ---
  // Deletes all cabinets currently in the `_selectedRacks` set.
  Future<void> _deleteSelectedRacks() async {
    if (_selectedRoom == null || _selectedRacks.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${_selectedRacks.length} Cabinets?', style: const TextStyle(color: Color(kColorText))),
        backgroundColor: const Color(kColorSurface),
        surfaceTintColor: Colors.transparent,
        content: const Text('Are you sure you want to delete the selected cabinets and unassign all their equipment?\n\nThis action cannot be undone.', style: TextStyle(color: Color(kColorText2))),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete', style: TextStyle(color: Color(kColorError)))),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Deleting ${_selectedRacks.length} cabinets...')),
    );

    int successCount = 0;
    List<String> errors = [];

    for (final rackId in _selectedRacks) {
      final res = await ApiService.deleteRack(roomId: _selectedRoom!.id, rackId: rackId);
      if (res['success'] == true) {
        successCount++;
      } else {
        errors.add(rackId);
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    final message = errors.isEmpty ? '$successCount cabinets deleted successfully.' : 'Failed to delete cabinets: ${errors.join(', ')}';
    final color = errors.isEmpty ? const Color(kColorSuccess) : const Color(kColorError);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));

    setState(() { _selectionMode = false; _selectedRacks.clear(); });
    _loadRackMap(_selectedRoom!.id);
  }

  // --- ROOM MANAGEMENT ---
  // Prompts the user and calls the API to create a new room.
  Future<void> _addRoom() async {
    final nameCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New Room', style: TextStyle(color: Color(kColorText))),
        backgroundColor: const Color(kColorSurface),
        surfaceTintColor: Colors.transparent,
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          style: const TextStyle(color: Color(kColorText)),
          decoration: const InputDecoration(hintText: 'Enter room name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Add', style: TextStyle(color: Color(kColorAccent)))),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final name = nameCtrl.text.trim();
      if (name.isEmpty) return;

      final shouldProceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm Add Room', style: TextStyle(color: Color(kColorText))),
          backgroundColor: const Color(kColorSurface),
          surfaceTintColor: Colors.transparent,
          content: Text('Are you sure you want to add the room "$name"?', style: const TextStyle(color: Color(kColorText2))),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
            TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Confirm', style: TextStyle(color: Color(kColorAccent)))),
          ],
        ),
      );

      if (shouldProceed != true || !mounted) return;

      final res = await ApiService.addRoom(name: name);
      if (mounted) {
        if (res['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Room added'), backgroundColor: Color(kColorSuccess)));
          
          dynamic newId;
          if (res['data'] is Map && res['data']['id'] != null) {
             newId = res['data']['id'];
          }
          _loadRooms(selectId: newId);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed to add room'), backgroundColor: const Color(kColorError)));
        }
      }
    }
  }

  // Prompts the user and calls the API to delete the currently selected room.
  Future<void> _deleteRoom() async {
    if (_selectedRoom == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Room?', style: TextStyle(color: Color(kColorText))),
        backgroundColor: const Color(kColorSurface),
        surfaceTintColor: Colors.transparent,
        content: Text('Are you sure you want to delete the room "${_selectedRoom!.name}"?\n\nThis action cannot be undone.', style: const TextStyle(color: Color(kColorText2))),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete', style: TextStyle(color: Color(kColorError)))),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final res = await ApiService.deleteRoom(roomId: _selectedRoom!.id);
      if (mounted) {
        if (res['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Room deleted'), backgroundColor: Color(kColorSuccess)));
          setState(() => _selectedRoom = null);
          _loadRooms();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed to delete room'), backgroundColor: const Color(kColorError)));
        }
      }
    }
  }

  // --- RACK MANAGEMENT ---
  // Renames a specific cabinet within the current room.
  Future<void> _renameRack(String oldId, String newId) async {
    if (_selectedRoom == null) return;
    final res = await ApiService.renameRack(
      roomId: _selectedRoom!.id,
      oldRackId: oldId,
      newRackId: newId,
    );
    if (res['success'] == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Renamed $oldId to $newId'), backgroundColor: const Color(kColorSuccess)));
      _loadRackMap(_selectedRoom!.id);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['error'] ?? 'Failed to rename'), backgroundColor: const Color(kColorError)));
    }
  }

  // Shows the dialog for renaming a cabinet.
  void _showRenameRackDialog(String currentId) {
    final ctrl = TextEditingController(text: currentId);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(kColorSurface),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('Rename Cabinet $currentId', style: const TextStyle(color: Color(kColorText))),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.text,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9 \-]'))],
          decoration: const InputDecoration(labelText: 'New Cabinet Name', isDense: true),
        ),
        actions: [
          TextButton(
            onPressed: () { ctrl.dispose(); Navigator.pop(context); },
            child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
          ),
          ElevatedButton(
            onPressed: () async {
              final newId = ctrl.text.trim();
              if (newId.isEmpty || newId == currentId) return;
              Navigator.pop(context);
              ctrl.dispose();
              await _renameRack(currentId, newId);
            },
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }

  // --- MAIN UI ---
  // Scaffold containing the drawer, app bar, room selector, and the rack visual grid.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      drawer: const AppDrawer(currentScreen: AppScreen.rackMap),
      appBar: _selectionMode
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _selectionMode = false;
                    _selectedRacks.clear();
                  });
                },
              ),
              title: Text('${_selectedRacks.length} selected'),
              backgroundColor: const Color(kColorSurface2),
              actions: [
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Delete Selected',
                  onPressed: _selectedRacks.isEmpty ? null : _deleteSelectedRacks,
                ),
              ],
            )
          : AppBar(
              title: const Text('Rack Map'),
              actions: [
                IconButton(icon: const Icon(Icons.refresh), onPressed: () => _loadRackMap(_selectedRoom?.id)),
              ],
            ),
      body: _loadingRooms
          ? const Center(child: CircularProgressIndicator())
          : _rooms.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.meeting_room_outlined,
                          size: 64, color: Color(kColorText2)),
                      const SizedBox(height: 16),
                      const Text(
                        'No Rooms Found',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(kColorText)),
                      ),
                      const SizedBox(height: 8),
                      const Text('Add a room to start mapping racks.',
                          style: TextStyle(color: Color(kColorText2))),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _addRoom,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Room'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    _buildRoomSelector(),
                    _buildSearchBar(),
                    _buildLegend(),
                    Expanded(child: _buildRackArea()),
                  ],
                ),
      floatingActionButton: _selectedRoom == null
          ? null
          : FloatingActionButton.small(
              onPressed: _showAddRackDialog,
              child: const Icon(Icons.add),
            ),
    );
  }

  // --- UI COMPONENTS ---
  // Horizontal list for switching between rooms, plus Add room button.
  Widget _buildRoomSelector() => Container(
        color: const Color(kColorSurface),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(left: 12),
                  children: [
                    _buildRoomChip(null, 'All Rooms'),
                    ..._rooms.map((r) => _buildRoomChip(r, r.name)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: IconButton(
                icon: const Icon(Icons.add_circle_outline, color: Color(kColorAccent)),
                onPressed: _addRoom,
                tooltip: 'Add Room',
              ),
            ),
          ],
        ),
      );

  Widget _buildRoomChip(Room? room, String label) {
    final isSelected = _selectedRoom?.id == room?.id;
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: GestureDetector(
        onTap: () {
          setState(() => _selectedRoom = room);
          _loadRackMap(room?.id);
        },
        onLongPress: room != null ? () {
          setState(() => _selectedRoom = room);
          _loadRackMap(room.id);
          _deleteRoom(); // The delete confirmation dialog is triggered here
        } : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? const Color(kColorAccent) : const Color(kColorSurface2),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: isSelected ? const Color(kColorAccent) : const Color(kColorBorder)),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(kColorText),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  // Optional search bar to quickly find equipment inside the currently selected room.
  Widget _buildSearchBar() {
    return Container(
      color: const Color(kColorSurface),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: SizedBox(
        height: 42,
        child: TextField(
          controller: _searchCtrl,
          textAlignVertical: TextAlignVertical.center,
          style: const TextStyle(color: Color(kColorText)),
          decoration: InputDecoration(
            hintText: _selectedRoom == null ? 'Search equipment across all rooms...' : 'Search equipment in this room...',
            prefixIcon: const Icon(Icons.search, color: Color(kColorText2)),
            filled: true,
            fillColor: const Color(kColorSurface2),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            suffixIcon: IconButton(
              icon: Icon(Icons.clear, size: 20, color: _searchQuery.isNotEmpty ? const Color(kColorText2) : Colors.transparent),
              onPressed: _searchQuery.isNotEmpty ? () => _searchCtrl.clear() : null,
            ),
          ),
        ),
      ),
    );
  }

  // Color legend for the rack slots.
  Widget _buildLegend() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            _legendDot(const Color(kColorSuccess), 'Occupied (Active)'),
            const SizedBox(width: 16),
            _legendDot(const Color(kColorWarning), 'Occupied (Inactive)'),
            const SizedBox(width: 16),
            _legendDot(const Color(kColorBorder), 'Empty'),
          ],
        ),
      );

  Widget _legendDot(Color color, String label) => Row(
        children: [
          Container(
            width: 12, height: 12,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Color(kColorText2), fontSize: 11)),
        ],
      );

  // The main grid area displaying all cabinets (racks) in the current room.
  Widget _buildRackArea() {
    if (_loadingRack) return const Center(child: CircularProgressIndicator());
    if (_racks.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.dns_outlined, color: Color(kColorText2), size: 48),
            const SizedBox(height: 12),
            Text(_selectedRoom == null ? 'No racks configured in any room' : 'No racks configured for this room',
                style: const TextStyle(color: Color(kColorText2))),
          ],
        ),
      );
    }

    // Filter racks based on search query
    final filtered = _racks.entries.where((e) {
      if (_searchQuery.isEmpty) return true;
      // Match Rack ID
      if (e.key.toLowerCase().contains(_searchQuery)) return true;
      // Match Equipment inside
      return e.value.any((s) =>
          (s.equipmentName?.toLowerCase().contains(_searchQuery) ?? false) ||
          (s.manufacturer?.toLowerCase().contains(_searchQuery) ?? false));
    }).toList();

    // Sort cabinets from least to greatest
    filtered.sort((a, b) {
      final aNum = int.tryParse(a.key);
      final bNum = int.tryParse(b.key);
      if (aNum != null && bNum != null) {
        return aNum.compareTo(bNum);
      }
      return a.key.compareTo(b.key);
    });

    if (filtered.isEmpty) {
      return const Center(
        child: Text('No matching equipment found.', style: TextStyle(color: Color(kColorText2))),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 150.0, // Each item can be at most 150px wide
        mainAxisSpacing: 16.0,
        crossAxisSpacing: 16.0,
        childAspectRatio: 1.0, // Make items square
      ),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final entry = filtered[index];
        return _buildRackColumn(entry.key, entry.value);
      },
    );
  }

  // An individual cabinet tile in the grid view.
  Widget _buildRackColumn(String rackId, List<RackSlot> slots) {
    final occupiedCount = slots.where((s) => s.isOccupied).length;
    final isSelected = _selectionMode && _selectedRacks.contains(rackId);

    return GestureDetector(
      onLongPress: () {
        if (_selectedRoom == null) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a specific room to manage cabinets.')));
          return;
        }
        if (!_selectionMode) {
          setState(() {
            _selectionMode = true;
            _selectedRacks.add(rackId);
          });
        }
      },
      onTap: () {
        if (_selectionMode) {
          setState(() {
            if (isSelected) {
              _selectedRacks.remove(rackId);
              if (_selectedRacks.isEmpty) {
                _selectionMode = false;
              }
            } else {
              _selectedRacks.add(rackId);
            }
          });
        } else {
          _showRackContents(rackId, slots);
        }
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(kColorSurface2),
              Color(kColorSurface),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: const Color(kColorAccent), width: 2.5)
              : Border.all(color: const Color(kColorBorder).withOpacity(0.8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Flexible(
                    flex: 2,
                    child: Icon(Icons.dns, size: 32, color: Color(kColorAccent)),
                  ),
                  const SizedBox(height: 6),
                  Flexible(
                    flex: 3,
                    child: Text(
                      rackId,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 13, height: 1.1),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('$occupiedCount items', style: const TextStyle(color: Color(kColorText2), fontSize: 11)),
                ],
              ),
            ),
            if (isSelected)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(color: Color(kColorAccent), shape: BoxShape.circle),
                  child: const Icon(Icons.check, color: Colors.white, size: 16),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // An individual slot within a cabinet's detailed view.
  // Displays the equipment name and status color.
  Widget _buildSlotTile(int num, RackSlot? slot, String rackId) {
    final occupied = slot?.isOccupied ?? false;
    final active   = slot?.isActive   ?? false;

    final bool matchesSearch = _searchQuery.isNotEmpty && occupied && (
      (slot!.equipmentName?.toLowerCase().contains(_searchQuery) ?? false) ||
      (slot.manufacturer?.toLowerCase().contains(_searchQuery) ?? false)
    );

    Color slotColor;

    if (matchesSearch) {
      slotColor = const Color(kColorAccent);
    } else if (occupied) {
      slotColor = active ? const Color(kColorSuccess) : const Color(kColorWarning);
    } else {
      slotColor = const Color(kColorBorder);
    }

    return GestureDetector(
      onTap: (occupied && slot != null) ? () {
        // Open equipment details directly on top without closing the cabinet
        _showEquipmentDetail(slot);
      } : null,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: occupied ? 4 : 2, horizontal: 16),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: occupied ? 12 : 8),
        decoration: BoxDecoration(
          color: occupied ? const Color(kColorSurface2) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: matchesSearch 
              ? Border.all(color: slotColor, width: 2) 
              : (occupied ? Border.all(color: const Color(kColorBorder).withOpacity(0.5)) : Border.all(color: const Color(kColorBorder).withOpacity(0.3))),
          boxShadow: occupied ? [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 4,
              offset: const Offset(0, 2),
            )
          ] : null,
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              alignment: Alignment.center,
              child: Text(
                '$num',
                style: TextStyle(color: occupied ? const Color(kColorText2) : const Color(kColorText2).withOpacity(0.5), fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),
            Container(width: 4, height: occupied ? 32 : 16, decoration: BoxDecoration(color: occupied ? slotColor : slotColor.withOpacity(0.5), borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 12),
            Expanded(
              child: occupied
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(slot!.equipmentName ?? '',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Color(kColorText), fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(slot.manufacturer ?? '',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Color(kColorText2), fontSize: 11)),
                      ],
                    )
                  : Text('Available',
                      style: TextStyle(color: const Color(kColorText2).withOpacity(0.5), fontSize: 11, fontStyle: FontStyle.italic)),
            ),
          ],
        ),
      ),
    );
  }

  // Dialog that opens when you tap on a cabinet, showing all its slots (empty & occupied).
  void _showRackContents(String rackId, List<RackSlot> slots) {
    final maxSlot = slots.isEmpty ? 0 : slots.map((s) => s.slotNumber).reduce((a, b) => a > b ? a : b);
    final slotMap = <int, RackSlot>{};
    for (final s in slots) { slotMap[s.slotNumber] = s; }
    final occupiedCount = slots.where((s) => s.isOccupied).length;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(kColorSurface),
        titlePadding: const EdgeInsets.fromLTRB(24, 16, 12, 12),
        contentPadding: EdgeInsets.zero,
        title: Row(
          children: [
            const Icon(Icons.dns, color: Color(kColorAccent)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('Cabinet $rackId', style: const TextStyle(color: Color(kColorText), fontSize: 18)),
                  ),
                  Text('Total Slots: $maxSlot', style: const TextStyle(color: Color(kColorText2), fontSize: 12)),
                ],
              ),
            ),
            if (_selectedRoom != null)
            IconButton(
              icon: const Icon(Icons.edit, color: Color(kColorText2), size: 22),
              tooltip: 'Rename Cabinet',
              onPressed: () {
                Navigator.pop(ctx);
                _showRenameRackDialog(rackId);
              },
            ),
            if (_selectedRoom != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(kColorError), size: 22),
              tooltip: 'Delete Cabinet',
              onPressed: () {
                Navigator.pop(ctx);
                _deleteRack(rackId);
              },
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Divider(height: 1, color: Color(kColorBorder)),
                if (occupiedCount == 0)
                  const Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Cabinet is empty', style: TextStyle(color: Color(kColorText2))),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: maxSlot,
                          itemBuilder: (ctx, i) {
                            final num = i + 1;
                            final slot = slotMap[num];
                            return _buildSlotTile(num, slot, rackId);
                          },
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: Color(kColorText2))),
          ),
        ],
      ),
    );
  }

  // Opens the detailed equipment view directly from a rack slot.
  void _showEquipmentDetail(RackSlot slot) {
    showDialog(
      context: context,
      builder: (_) => _EquipmentDetailView(
        equipmentId: slot.equipmentId!,
        rackId: slot.rackId,
        slotNumber: slot.slotNumber,
      ),
    );
  }

  // Deletes an entire cabinet and unassigns all equipment currently inside it.
  Future<void> _deleteRack(String rackId) async {
    if (_selectedRoom == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('Delete Rack $rackId?', style: const TextStyle(color: Color(kColorText))),
        ),
        backgroundColor: const Color(kColorSurface),
        surfaceTintColor: Colors.transparent,
        content: const Text('This will delete the rack and unassign all slots.', style: TextStyle(color: Color(kColorText2))),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete', style: TextStyle(color: Color(kColorError)))),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final res = await ApiService.deleteRack(roomId: _selectedRoom!.id, rackId: rackId);
      if (res['success'] == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Rack $rackId deleted'), backgroundColor: const Color(kColorSuccess)));
        _loadRackMap(_selectedRoom!.id);
      } else if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed'), backgroundColor: const Color(kColorError)));
      }
    }
  }

  // Dialog for adding a new empty cabinet to the current room.
  void _showAddRackDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(kColorSurface),
        title: const Text('Add Cabinet', style: TextStyle(color: Color(kColorText))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter cabinet details below.',
                style: TextStyle(color: Color(kColorText2), fontSize: 13)),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.text,
              textCapitalization: TextCapitalization.words,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9 \-]'))],
              decoration: const InputDecoration(
                labelText: 'Cabinet Name',
                hintText: 'e.g. 01, 02, Server Rack A',
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () { 
              ctrl.dispose(); 
              Navigator.pop(context); 
            },
            child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
          ),
          ElevatedButton(
            onPressed: () async {
              final rackId = ctrl.text.trim();

              if (rackId.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Cabinet Name cannot be empty'), backgroundColor: Color(kColorError)));
                return;
              }

              // Check for duplicate cabinet ID in the current room
              if (_racks.containsKey(rackId)) {
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Cabinet "$rackId" already exists in this room.'), backgroundColor: const Color(kColorError)));
                return;
              }

              final shouldProceed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Confirm Add Cabinet', style: TextStyle(color: Color(kColorText))),
                  backgroundColor: const Color(kColorSurface),
                  surfaceTintColor: Colors.transparent,
                  content: Text('Are you sure you want to add cabinet "$rackId"?', style: const TextStyle(color: Color(kColorText2))),
                  actions: [
                    TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
                    TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Confirm', style: TextStyle(color: Color(kColorAccent)))),
                  ],
                ),
              );

              if (shouldProceed != true) return;

              Navigator.pop(context);
              ctrl.dispose();

              final res = await ApiService.addRack(
                roomId: _selectedRoom!.id,
                rackId: rackId,
                slots: 42, // Default value since input was removed
              );
              if (res['success'] == true && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Cabinet added successfully. Refreshing...')));
                // The AppStateService will trigger a reload, so no need for optimistic UI update.
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed to add cabinet'), backgroundColor: const Color(kColorError)));
              }
            },
            child: const Text('Add Cabinet'),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            SizedBox(
              width: 90,
              child: Text(label,
                  style: const TextStyle(color: Color(kColorText2), fontSize: 13)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      color: Color(kColorText),
                      fontWeight: FontWeight.w500,
                      fontSize: 13)),
            ),
          ],
        ),
      );
}

// --- DETAILS VIEW WIDGET ---
// A local stateful widget to fetch and display the detailed info
// of the equipment selected from a rack slot.
class _EquipmentDetailView extends StatefulWidget {
  final String equipmentId;
  final String rackId;
  final int slotNumber;

  const _EquipmentDetailView({
    required this.equipmentId,
    required this.rackId,
    required this.slotNumber,
  });

  @override
  State<_EquipmentDetailView> createState() => _EquipmentDetailViewState();
}

class _EquipmentDetailViewState extends State<_EquipmentDetailView> {
  final _formKey = GlobalKey<FormState>();
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  // Using a map for controllers to easily manage them
  final Map<String, TextEditingController> _controllers = {
    'unique_id': TextEditingController(),
    'site': TextEditingController(),
    'activity_id': TextEditingController(),
    'expansion_id': TextEditingController(),
    'neid': TextEditingController(), // Cabinet Name
    'model': TextEditingController(),
    'manufacturer': TextEditingController(),
    'type': TextEditingController(),
    'slot_no': TextEditingController(),
    'card_no': TextEditingController(),
    'port_no': TextEditingController(),
    'board_name': TextEditingController(),
    'part_number': TextEditingController(),
    'serial_number': TextEditingController(),
    'asset_number': TextEditingController(),
    'number_of_cards': TextEditingController(),
    'number_of_ports': TextEditingController(),
  };
  bool _withSubcards = false;
  bool _isActive = true;
  String _unitName = '';
  String _roomName = '';
  bool _isEditing = false;
  String _lastUpdated = 'N/A';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _controllers.forEach((_, controller) => controller.dispose());
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      final doc = await FirebaseFirestore.instance.collection('equipment').doc(widget.equipmentId).get();
      if (!mounted) return;

      if (doc.exists) {
        final data = doc.data()!;
        _controllers.forEach((key, controller) {
          controller.text = (data[key] ?? '').toString();
        });

        String lastUpd = 'N/A';
        if (data['updated_at'] != null) {
          try {
            final dt = (data['updated_at'] as Timestamp).toDate().toLocal();
            lastUpd = DateFormat('MM/dd/yy').format(dt);
          } catch (_) {}
        }

        // Handle specific/mapped fields
        _controllers['manufacturer']!.text = data['manufacturer'] ?? '';
        _controllers['neid']!.text = data['cabinet'] ?? ''; // NEID is cabinet
        _controllers['number_of_ports']!.text = (data['port_count'] ?? 0).toString();

        setState(() {
          _unitName = data['unit_name'] ?? 'Unknown';
          _roomName = data['room'] ?? 'Unknown';
          _isActive = data['is_active'] ?? true;
          _withSubcards = data['with_subcards'] ?? false;
          _lastUpdated = lastUpd;
          _loading = false;
        });
      } else {
        setState(() { _error = 'Equipment not found.'; _loading = false; });
      }
    } catch (e) {
      if (mounted) setState(() { _error = 'Failed to load details: $e'; _loading = false; });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _submitting = true; _error = null; });

    final Map<String, dynamic> detailsToUpdate = {};
    _controllers.forEach((key, controller) {
      detailsToUpdate[key] = controller.text;
    });

    // Convert numeric fields from text
    detailsToUpdate['number_of_cards'] = int.tryParse(_controllers['number_of_cards']!.text) ?? 0;
    detailsToUpdate['port_count'] = int.tryParse(_controllers['number_of_ports']!.text) ?? 0;

    // Map back special fields
    detailsToUpdate['cabinet'] = detailsToUpdate.remove('neid');
    detailsToUpdate.remove('number_of_ports'); // it's now port_count

    detailsToUpdate['is_active'] = _isActive;
    detailsToUpdate['with_subcards'] = _withSubcards;

    final res = await ApiService.updateEquipmentDetails(
      equipmentId: widget.equipmentId,
      newData: detailsToUpdate,
    );

    if (!mounted) return;

    if (res['success'] == true) {
      AppStateService().notifyEquipmentUpdated();
      Navigator.of(context).pop(); // Close dialog
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Equipment updated successfully'), backgroundColor: Color(kColorSuccess)),
      );
    } else {
      setState(() {
        _error = res['error']?.toString() ?? 'Update failed';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AlertDialog(backgroundColor: Color(kColorSurface), content: SizedBox(height: 150, child: Center(child: CircularProgressIndicator())));
    }
    if (_error != null) {
      return AlertDialog(backgroundColor: const Color(kColorSurface), content: SizedBox(height: 150, child: Center(child: Text(_error!, style: const TextStyle(color: Color(kColorError))))), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close', style: TextStyle(color: Color(kColorText2))))]);
    }

    return AlertDialog(
      backgroundColor: const Color(kColorSurface),
      title: Row(
        children: [
          Icon(_isEditing ? Icons.edit_note : Icons.info_outline, color: const Color(kColorAccent)),
          const SizedBox(width: 12),
          Expanded(child: Text(_isEditing ? 'Edit Equipment Details' : 'Equipment Details', style: const TextStyle(color: Color(kColorText), fontSize: 18))),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_unitName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(kColorText))),
                const SizedBox(height: 4),
                Text('$_roomName / ${widget.rackId} / Slot ${widget.slotNumber}', style: const TextStyle(fontSize: 14, color: Color(kColorText2))),
                const Divider(height: 24, color: Color(kColorBorder)),
                _buildField('unique_id', 'Unique ID'),
                _buildField('site', 'Site'),
                _buildField('activity_id', 'Activity ID'),
                _buildField('expansion_id', 'Expansion ID'),
                _buildField('neid', 'NE ID (Cabinet)', editable: true),
                _buildField('model', 'Model'),
                _buildField('manufacturer', 'Manufacturer', editable: true),
                _buildField('type', 'Type'),
                _buildField('slot_no', 'Slot No'),
                _buildField('card_no', 'Card No'),
                _buildField('port_no', 'Port No'),
                _buildSwitch('with_subcards', 'With Subcards?'),
                _buildField('number_of_cards', 'Number of Cards', keyboardType: TextInputType.number),
                _buildField('number_of_ports', 'Number of Ports', keyboardType: TextInputType.number),
                _buildField('board_name', 'Board Name'),
                _buildField('part_number', 'Part Number / BOM Code'),
                _buildField('serial_number', 'Serial Number'),
                _buildField('asset_number', 'Asset Number'),
                _buildSwitch('is_active', 'Status'),
                if (!_isEditing) ...[
                  const Divider(height: 24, color: Color(kColorBorder)),
                  const Text('Last Updated', style: TextStyle(color: Color(kColorText2), fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(_lastUpdated, style: const TextStyle(color: Color(kColorText), fontSize: 13, fontWeight: FontWeight.w500)),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(_error!, style: const TextStyle(color: Color(kColorError))),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: _isEditing
          ? [
              TextButton(onPressed: () { setState(() => _isEditing = false); _loadData(); }, child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save Changes'),
              )
            ]
          : [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close', style: TextStyle(color: Color(kColorText2)))),
              ElevatedButton.icon(
                icon: const Icon(Icons.edit, size: 16),
                onPressed: () => setState(() => _isEditing = true),
                label: const Text('Edit'),
              )
            ],
    );
  }

  Widget _buildField(String key, String label, {bool editable = true, TextInputType keyboardType = TextInputType.text}) {
    if (!_isEditing) {
      final val = _controllers[key]!.text;
      return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(label, style: const TextStyle(color: Color(kColorText2), fontSize: 13)),
            ),
            Expanded(
              child: Text(val.isEmpty ? '-' : val, style: const TextStyle(color: Color(kColorText), fontWeight: FontWeight.w500, fontSize: 13)),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: TextFormField(
        controller: _controllers[key],
        enabled: editable,
        keyboardType: keyboardType,
        style: TextStyle(color: editable ? const Color(kColorText) : const Color(kColorText2)),
        decoration: InputDecoration(labelText: label, isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12)),
      ),
    );
  }

  Widget _buildSwitch(String key, String label) {
    bool isSubcard = key == 'with_subcards';
    bool currentValue = isSubcard ? _withSubcards : _isActive;

    if (!_isEditing) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(label, style: const TextStyle(color: Color(kColorText2), fontSize: 13)),
            ),
            Expanded(
              child: Text(currentValue ? (isSubcard ? 'Yes' : 'Active') : (isSubcard ? 'No' : 'Inactive'), style: const TextStyle(color: Color(kColorText), fontWeight: FontWeight.w500, fontSize: 13)),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(kColorText), fontSize: 14)),
          Switch(
            value: currentValue,
            onChanged: (val) => setState(() {
              if (isSubcard) {
                _withSubcards = val;
              } else {
                _isActive = val;
              }
            }),
          ),
        ],
      ),
    );
  }
}
