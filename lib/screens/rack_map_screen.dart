import 'dart:async';
import 'package:flutter/material.dart';
import '../config/constants.dart';
import '../models/room.dart';
import '../models/equipment.dart';
import '../services/api_service.dart';
import '../services/app_state_service.dart';

class RackMapScreen extends StatefulWidget {
  const RackMapScreen({super.key});

  @override
  State<RackMapScreen> createState() => _RackMapScreenState();
}

class _RackMapScreenState extends State<RackMapScreen> {
  List<Room> _rooms = [];
  Room? _selectedRoom;
  bool _loadingRooms = true;
  bool _loadingRack  = false;
  Map<String, List<RackSlot>> _racks = {};
  StreamSubscription? _updateSubscription;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadRooms();
    _updateSubscription = AppStateService().equipmentUpdatedStream.listen((_) {
      if (mounted) _loadRooms();
    });
    _searchCtrl.addListener(() {
      setState(() => _searchQuery = _searchCtrl.text.toLowerCase().trim());
    });
  }

  @override
  void dispose() {
    _updateSubscription?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRooms({int? selectId}) async {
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
          try { next = rooms.firstWhere((r) => r.id == selectId); } catch (_) {}
        }
        if (next == null && _selectedRoom != null) {
          try { next = rooms.firstWhere((r) => r.id == _selectedRoom!.id); } catch (_) {}
        }
        if (next == null && rooms.isNotEmpty) {
          next = rooms.first;
        }

        _selectedRoom = next;
        if (_selectedRoom != null) {
          _loadRackMap(_selectedRoom!.id);
        }
      });
    } catch (_) {
      if (mounted) setState(() => _loadingRooms = false);
    }
  }

  Future<void> _loadRackMap(int roomId) async {
    setState(() { _loadingRack = true; _racks = {}; });
    try {
      final json = await ApiService.getRackMap(roomId);
      if (!mounted) return;
      if (json['success'] == true) {
        final rawRacks = json['racks'] as Map<String, dynamic>? ?? {};
        final parsed = <String, List<RackSlot>>{};
        rawRacks.forEach((key, val) {
          parsed[key] = (val as List).map((s) => RackSlot.fromJson(s)).toList();
        });
        setState(() { _racks = parsed; _loadingRack = false; });
      } else {
        setState(() => _loadingRack = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loadingRack = false);
    }
  }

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
          
          int? newId;
          if (res['data'] is Map && res['data']['id'] != null) {
             newId = int.tryParse(res['data']['id'].toString());
          }
          _loadRooms(selectId: newId);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed to add room'), backgroundColor: const Color(kColorError)));
        }
      }
    }
  }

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

  void _showRenameRackDialog(String currentId) {
    final ctrl = TextEditingController(text: currentId);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(kColorSurface),
        title: Text('Rename Rack $currentId', style: const TextStyle(color: Color(kColorText))),
        content: TextField(
          controller: ctrl,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'New Rack ID', isDense: true),
        ),
        actions: [
          TextButton(
            onPressed: () { ctrl.dispose(); Navigator.pop(context); },
            child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
          ),
          ElevatedButton(
            onPressed: () async {
              final newId = ctrl.text.trim().toUpperCase();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(
        title: const Text('Rack Map'),
        actions: [
          if (_selectedRoom != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => _loadRackMap(_selectedRoom!.id),
            ),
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

  Widget _buildRoomSelector() => Container(
        color: const Color(kColorSurface),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<Room>(
                isExpanded: true,
                initialValue: _selectedRoom,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                ),
                dropdownColor: const Color(kColorSurface2),
                style: const TextStyle(color: Color(kColorText), fontSize: 14),
                items: _rooms.map((r) => DropdownMenuItem(
                  value: r,
                  child: Text(
                    '${r.name} (${r.floor}) — ${r.occupiedSlots}/${r.slotCount}',
                    overflow: TextOverflow.ellipsis,
                  ),
                )).toList(),
                onChanged: (r) {
                  if (r == null) return;
                  setState(() => _selectedRoom = r);
                  _loadRackMap(r.id);
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.add_circle_outline, color: Color(kColorAccent)),
              onPressed: _addRoom,
              tooltip: 'Add Room',
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(kColorError)),
              onPressed: _selectedRoom == null ? null : _deleteRoom,
              tooltip: 'Delete Room',
            ),
          ],
        ),
      );

  Widget _buildSearchBar() {
    if (_selectedRoom == null) return const SizedBox.shrink();
    return Container(
      color: const Color(kColorSurface),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: TextField(
        controller: _searchCtrl,
        style: const TextStyle(color: Color(kColorText)),
        decoration: InputDecoration(
          hintText: 'Search equipment in this room...',
          prefixIcon: const Icon(Icons.search, color: Color(kColorText2)),
          filled: true,
          fillColor: const Color(kColorSurface2),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(icon: const Icon(Icons.clear, size: 20, color: Color(kColorText2)), onPressed: () => _searchCtrl.clear())
              : null,
        ),
      ),
    );
  }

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

  Widget _buildRackArea() {
    if (_loadingRack) return const Center(child: CircularProgressIndicator());
    if (_racks.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.dns_outlined, color: Color(kColorText2), size: 48),
            SizedBox(height: 12),
            Text('No racks configured for this room',
                style: TextStyle(color: Color(kColorText2))),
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
          (s.brand?.toLowerCase().contains(_searchQuery) ?? false));
    }).toList();

    if (filtered.isEmpty) {
      return const Center(
        child: Text('No matching equipment found.', style: TextStyle(color: Color(kColorText2))),
      );
    }

    return SingleChildScrollView( // Allows vertical scrolling if the grid is tall
      padding: const EdgeInsets.all(16),
      child: Wrap(
        spacing: 16, // Horizontal space between racks
        runSpacing: 16, // Vertical space between rows of racks
        children: filtered.map((e) => _buildRackColumn(e.key, e.value)).toList(),
      ),
    );
  }

  Widget _buildRackColumn(String rackId, List<RackSlot> slots) {
    final occupiedCount = slots.where((s) => s.isOccupied).length;

    return GestureDetector(
      onTap: () => _showRackContents(rackId, slots),
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: const Color(kColorSurface),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(kColorBorder)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 4,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.dns, size: 32, color: Color(kColorAccent)),
            const SizedBox(height: 8),
            Text(rackId,
                style: const TextStyle(
                    color: Color(kColorText), fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            Text('$occupiedCount items',
                style: const TextStyle(color: Color(kColorText2), fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildSlotTile(int num, RackSlot? slot, String rackId) {
    final occupied = slot?.isOccupied ?? false;
    final active   = slot?.isActive   ?? false;

    final bool matchesSearch = _searchQuery.isNotEmpty && occupied && (
      (slot!.equipmentName?.toLowerCase().contains(_searchQuery) ?? false) ||
      (slot.brand?.toLowerCase().contains(_searchQuery) ?? false)
    );

    Color bgColor;
    Color borderColor;
    double borderWidth = 1.0;

    if (matchesSearch) {
      bgColor     = const Color(kColorAccent).withOpacity(0.35);
      borderColor = const Color(kColorAccent);
      borderWidth = 2.0;
    } else if (occupied) {
      bgColor     = (active ? const Color(kColorSuccess) : const Color(kColorWarning)).withOpacity(0.15);
      borderColor = active ? const Color(kColorSuccess) : const Color(kColorWarning);
    } else {
      bgColor     = const Color(kColorSurface2);
      borderColor = const Color(kColorBorder);
    }

    return GestureDetector(
      onTap: () {
        if (occupied && slot != null) {
          _showSlotDetail(slot, rackId);
        } else {
          _showAssignDialog(rackId, num);
        }
      },
      child: Container(
        width: double.infinity,
        height: 52,
        margin: const EdgeInsets.only(top: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          border: Border.all(color: borderColor, width: borderWidth),
        ),
        child: Row(
          children: [
            Text('$num',
                style: const TextStyle(
                    color: Color(kColorText2), fontSize: 10, fontWeight: FontWeight.w600)),
            const SizedBox(width: 6),
            Expanded(
              child: occupied
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(slot!.equipmentName ?? '',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Color(kColorText), fontSize: 10)),
                        Text(slot.brand ?? '',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Color(kColorText2), fontSize: 9)),
                      ],
                    )
                  : const Text('— empty —',
                      style: TextStyle(color: Color(kColorText2), fontSize: 10)),
            ),
          ],
        ),
      ),
    );
  }

  void _showRackContents(String rackId, List<RackSlot> slots) {
    final maxSlot = slots.isEmpty ? 42 : slots.map((s) => s.slotNumber).reduce((a, b) => a > b ? a : b);
    final slotMap = <int, RackSlot>{};
    for (final s in slots) { slotMap[s.slotNumber] = s; }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(kColorSurface),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, controller) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cabinet $rackId',
                          style: const TextStyle(
                              color: Color(kColorText),
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                      Text('Total Slots: $maxSlot',
                          style: const TextStyle(color: Color(kColorText2), fontSize: 12)),
                    ],
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Color(kColorText2)),
                        onPressed: () => _showRenameRackDialog(rackId),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Color(kColorError)),
                        onPressed: () {
                          Navigator.pop(context);
                          _deleteRack(rackId);
                        },
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.add_circle, color: Color(kColorAccent), size: 32),
                        onPressed: () => _showAddEquipmentDialog(rackId),
                        tooltip: 'Add Equipment',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                      controller: controller,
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
    );
  }

  void _showSlotDetail(RackSlot slot, String rackId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(kColorSurface),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(slot.equipmentName ?? 'Equipment',
                style: const TextStyle(
                    color: Color(kColorText),
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            _row('Brand',     slot.brand     ?? '—'),
            _row('Port Type', slot.portType  ?? '—'),
            _row('Status',    slot.status    ?? '—'),
            _row('Rack',   '$rackId / Slot ${slot.slotNumber}'),
            _row('Assigned',  slot.assignedAt?.substring(0, 10) ?? '—'),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(kColorError)),
                icon: const Icon(Icons.remove_circle_outline),
                label: const Text('Unassign from Slot'),
                onPressed: () async {
                  Navigator.pop(context);
                  await _unassign(rackId, slot.slotNumber);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _unassign(String rackId, int slotNum) async {
    final res = await ApiService.unassignSlot(
      roomId:     _selectedRoom!.id,
      rackId:     rackId,
      slotNumber: slotNum,
    );
    if (res['success'] == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Slot unassigned')));
      _loadRackMap(_selectedRoom!.id);
    }
  }

  Future<void> _deleteRack(String rackId) async {
    if (_selectedRoom == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Rack $rackId?', style: const TextStyle(color: Color(kColorText))),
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

  Future<void> _showAddEquipmentDialog(String rackId) async {
    // 1. Fetch available equipment
    List<Equipment> suggestions = [];
    try {
      suggestions = await ApiService.getEquipment();
    } catch (_) {}

    // Filter out equipment already in this cabinet
    final currentRoom = _selectedRoom?.name ?? '';
    suggestions = suggestions.where((e) => !(e.room == currentRoom && e.cabinet == rackId)).toList();

    Equipment? selected;

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(kColorSurface),
        title: const Text('Add Equipment to Rack', style: TextStyle(color: Color(kColorText))),
        content: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Search for registered equipment to add to this rack.',
                style: TextStyle(color: Color(kColorText2), fontSize: 13),
              ),
              const SizedBox(height: 16),
              Autocomplete<Equipment>(
                optionsBuilder: (TextEditingValue textEditingValue) {
                  if (textEditingValue.text.isEmpty) {
                    return const Iterable<Equipment>.empty();
                  }
                  return suggestions.where((Equipment option) {
                    return option.unitName.toLowerCase().contains(textEditingValue.text.toLowerCase()) ||
                           option.brand.toLowerCase().contains(textEditingValue.text.toLowerCase());
                  });
                },
                displayStringForOption: (Equipment option) => option.unitName,
                onSelected: (Equipment selection) {
                  selected = selection;
                },
                fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
                  return TextField(
                    controller: textEditingController,
                    focusNode: focusNode,
                    style: const TextStyle(color: Color(kColorText)),
                    decoration: const InputDecoration(
                      labelText: 'Search Equipment',
                      hintText: 'Enter name or brand',
                      isDense: true,
                      prefixIcon: Icon(Icons.search, color: Color(kColorText2)),
                    ),
                  );
                },
                optionsViewBuilder: (context, onSelected, options) {
                  return Align(
                    alignment: Alignment.topLeft,
                    child: Material(
                      elevation: 4.0,
                      color: const Color(kColorSurface2),
                      child: Container(
                        width: 250,
                        constraints: const BoxConstraints(maxHeight: 200),
                        child: ListView.builder(
                          padding: EdgeInsets.zero,
                          itemCount: options.length,
                          itemBuilder: (BuildContext context, int index) {
                            final Equipment option = options.elementAt(index);
                            return ListTile(
                              title: Text(option.unitName, style: const TextStyle(color: Color(kColorText))),
                              subtitle: Text(
                                '${option.brand} • ${option.room}', 
                                style: const TextStyle(color: Color(kColorText2), fontSize: 11)
                              ),
                              onTap: () => onSelected(option),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
          ),
          ElevatedButton(
            onPressed: () async {
              if (selected == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Please select a registered equipment.'),
                    backgroundColor: Color(kColorError)));
                return;
              }
              Navigator.pop(ctx);
              
              // Move equipment to this cabinet
              final res = await ApiService.renameEquipment(
                equipmentId: selected!.id,
                newUnitName: selected!.unitName,
                newBrand: selected!.brand,
                newDescription: selected!.description,
                newRoom: _selectedRoom!.name,
                newCabinet: rackId,
              );

              if (mounted) {
                if (res['success'] == true) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Equipment added to rack'), backgroundColor: Color(kColorSuccess)));
                  _loadRackMap(_selectedRoom!.id);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed'), backgroundColor: const Color(kColorError)));
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showAssignDialog(String rackId, int slotNum) async {
    List<Equipment> available = [];
    try { available = await ApiService.getUnassignedEquipment(); } catch (_) {}

    if (!mounted) return;
    Equipment? selected;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: const Color(kColorSurface),
          title: Text('Assign to $rackId / Slot $slotNum',
              style: const TextStyle(color: Color(kColorText))),
          content: available.isEmpty
              ? const Text('No unassigned equipment available',
                  style: TextStyle(color: Color(kColorText2)))
              : DropdownButtonFormField<Equipment>(
                  initialValue: selected,
                  dropdownColor: const Color(kColorSurface2),
                  style: const TextStyle(color: Color(kColorText)),
                  decoration: const InputDecoration(isDense: true),
                  hint: const Text('Select equipment',
                      style: TextStyle(color: Color(kColorText2))),
                  items: available.map((e) => DropdownMenuItem(
                    value: e,
                    child: Text('${e.unitName} (${e.brand})'),
                  )).toList(),
                  onChanged: (e) => setLocal(() => selected = e),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
            ),
            if (available.isNotEmpty)
              ElevatedButton(
                onPressed: selected == null ? null : () async {
                  Navigator.pop(ctx);
                  final res = await ApiService.assignSlot(
                    roomId:      _selectedRoom!.id,
                    rackId:      rackId,
                    slotNumber:  slotNum,
                    equipmentId: selected!.id,
                  );
                  if (res['success'] == true && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Equipment assigned!')));
                    _loadRackMap(_selectedRoom!.id);
                  }
                },
                child: const Text('Assign'),
              ),
          ],
        ),
      ),
    );
  }

  void _showAddRackDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(kColorSurface),
        title: const Text('Add Rack', style: TextStyle(color: Color(kColorText))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter rack details below.',
                style: TextStyle(color: Color(kColorText2), fontSize: 13)),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Rack ID',
                hintText: 'e.g. 01, 02',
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
              final rackId = ctrl.text.trim().toUpperCase();

              if (rackId.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Rack ID cannot be empty'), backgroundColor: Color(kColorError)));
                return;
              }

              // Check for duplicate cabinet ID in the current room
              if (_racks.containsKey(rackId)) {
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Rack "$rackId" already exists in this room.'), backgroundColor: const Color(kColorError)));
                return;
              }

              final shouldProceed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Confirm Add Rack', style: TextStyle(color: Color(kColorText))),
                  backgroundColor: const Color(kColorSurface),
                  surfaceTintColor: Colors.transparent,
                  content: Text('Are you sure you want to add rack "$rackId"?', style: const TextStyle(color: Color(kColorText2))),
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
                    const SnackBar(content: Text('Rack added successfully. Refreshing...')));
                // The AppStateService will trigger a reload, so no need for optimistic UI update.
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed to add rack'), backgroundColor: const Color(kColorError)));
              }
            },
            child: const Text('Add Rack'),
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
