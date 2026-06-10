import 'package:flutter/material.dart';
import '../config/constants.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';

class RoomManagementScreen extends StatefulWidget {
  const RoomManagementScreen({super.key});

  @override
  State<RoomManagementScreen> createState() => _RoomManagementScreenState();
}

class _RoomManagementScreenState extends State<RoomManagementScreen> {
  bool _loading = true;
  String? _error;
  List<Room> _rooms = [];

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  Future<void> _loadRooms() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rooms = await ApiService.getRooms();
      if (mounted) {
        setState(() {
          _rooms = rooms;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load rooms: $e';
          _loading = false;
        });
      }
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

      final res = await ApiService.addRoom(name: name);
      if (!mounted) return;

      if (res['success'] == true) {
        _loadRooms();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['error'] ?? 'Failed to add room'), backgroundColor: const Color(kColorError)),
        );
      }
    }
  }

  Future<void> _deleteRoom(Room room) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Room?', style: TextStyle(color: Color(kColorText))),
        backgroundColor: const Color(kColorSurface),
        surfaceTintColor: Colors.transparent,
        content: Text('Are you sure you want to delete the room "${room.name}"?\n\nThis action cannot be undone.', style: const TextStyle(color: Color(kColorText2))),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete', style: TextStyle(color: Color(kColorError))),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final res = await ApiService.deleteRoom(roomId: room.id!);
      if (!mounted) return;

      if (res['success'] == true) {
        _loadRooms();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Room deleted'), backgroundColor: Color(kColorSuccess)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['error'] ?? 'Failed to delete room'), backgroundColor: const Color(kColorError)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(title: const Text('Rack Map')),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: _addRoom,
        tooltip: 'Add Room',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(child: Text(_error!, style: const TextStyle(color: Color(kColorError))));
    }
    if (_rooms.isEmpty) {
      return const Center(child: Text('No rooms found. Add one to get started.', style: TextStyle(color: Color(kColorText2))));
    }
    return RefreshIndicator(
      onRefresh: _loadRooms,
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: _rooms.length,
        itemBuilder: (ctx, index) {
          final room = _rooms[index];
          return Card(
            child: ListTile(
              title: Text(room.name),
              subtitle: Text(room.description ?? 'No description', style: const TextStyle(color: Color(kColorText2))),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Color(kColorError)),
                onPressed: () => _deleteRoom(room),
                tooltip: 'Delete Room',
              ),
            ),
          );
        },
      ),
    );
  }
}