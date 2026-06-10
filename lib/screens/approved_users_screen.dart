import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/constants.dart';
import '../services/api_service.dart';

class ApprovedUsersScreen extends StatefulWidget {
  const ApprovedUsersScreen({super.key});

  @override
  State<ApprovedUsersScreen> createState() => _ApprovedUsersScreenState();
}

class _ApprovedUsersScreenState extends State<ApprovedUsersScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _approvedUsers = [];
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadApprovedUsers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadApprovedUsers() async {
    setState(() => _isLoading = true);
    try {
      final users = await ApiService.getApprovedUsers();
      
      // Sort alphabetically by username
      users.sort((a, b) {
        final nameA = (a['username'] ?? '').toString().toLowerCase();
        final nameB = (b['username'] ?? '').toString().toLowerCase();
        return nameA.compareTo(nameB);
      });

      if (mounted) setState(() { _approvedUsers = users; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _revokeAccess(String userId, String username) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revoke Access?', style: TextStyle(color: Color(kColorText))),
        content: Text('Are you sure you want to revoke access for "$username"? They will no longer be able to log in.', style: const TextStyle(color: Color(kColorText2))),
        backgroundColor: const Color(kColorSurface),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Revoke', style: TextStyle(color: Color(kColorError), fontWeight: FontWeight.bold))),
        ],
      )
    );

    if (confirm == true && mounted) {
      final res = await ApiService.updateUserStatus(userId, 'denied');
      if (mounted) {
        if (res['success'] == true) {
          try {
            await FirebaseFirestore.instance.collection('user_audit_logs').add({
              'username': username,
              'action': 'Access Revoked',
              'details': 'Admin revoked access for this account.',
              'performed_by': ApiService.currentUser,
              'timestamp': FieldValue.serverTimestamp(),
              'expires_at': Timestamp.fromDate(DateTime.now().add(const Duration(days: 30))),
            });
          } catch (_) {}

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Access revoked for "$username".'), backgroundColor: const Color(kColorSuccess)),
          );
          _loadApprovedUsers(); // Refresh list
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res['error'] ?? 'Failed to update status.'), backgroundColor: const Color(kColorError)),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final filteredUsers = query.isEmpty 
        ? _approvedUsers 
        : _approvedUsers.where((u) => (u['username'] ?? '').toString().toLowerCase().contains(query)).toList();

    return Scaffold(
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(
        title: const Text('Approved Users'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search approved users...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredUsers.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _approvedUsers.isNotEmpty ? Icons.search_off : Icons.people_outline,
                              size: 80,
                              color: const Color(kColorAccent).withOpacity(0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _approvedUsers.isNotEmpty ? 'No Results Found' : 'No Approved Users',
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(kColorText)),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _approvedUsers.isNotEmpty ? 'Try adjusting your search terms.' : 'Approved user accounts will be listed here.',
                              style: const TextStyle(fontSize: 16, color: Color(kColorText2)),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadApprovedUsers,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: filteredUsers.length,
                          itemBuilder: (context, index) {
                            final user = filteredUsers[index];
                            final username = user['username'] ?? 'No Name';
                            final userId = user['id'] ?? '';
                            final isAdmin = user['is_admin'] == true;
                            final initial = username.isNotEmpty ? username[0].toUpperCase() : '?';
                            final avatarColor = Colors.primaries[username.hashCode % Colors.primaries.length];

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: avatarColor.withOpacity(0.2),
                                      child: isAdmin 
                                          ? Icon(Icons.admin_panel_settings, color: avatarColor)
                                          : Text(initial, style: TextStyle(color: avatarColor, fontWeight: FontWeight.bold)),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(username, style: const TextStyle(color: Color(kColorText), fontSize: 16, fontWeight: FontWeight.w600)),
                                          if (isAdmin) const Text('Administrator', style: TextStyle(color: Color(kColorSuccess), fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    if (!isAdmin) TextButton(onPressed: () => _revokeAccess(userId, username), child: const Text('Revoke', style: TextStyle(color: Color(kColorError)))),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}