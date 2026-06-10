import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/constants.dart';
import '../services/api_service.dart';

class PendingApprovalsScreen extends StatefulWidget {
  const PendingApprovalsScreen({super.key});

  @override
  State<PendingApprovalsScreen> createState() => _PendingApprovalsScreenState();
}

class _PendingApprovalsScreenState extends State<PendingApprovalsScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _pendingUsers = [];
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPendingUsers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPendingUsers() async {
    setState(() => _isLoading = true);
    try {
      final users = await ApiService.getPendingUsers();
      
      // Sort newest first
      users.sort((a, b) {
        DateTime t1 = DateTime(2000);
        DateTime t2 = DateTime(2000);
        if (a['created_at'] != null && a['created_at'] is Timestamp) t1 = (a['created_at'] as Timestamp).toDate();
        if (b['created_at'] != null && b['created_at'] is Timestamp) t2 = (b['created_at'] as Timestamp).toDate();
        return t2.compareTo(t1);
      });

      if (mounted) setState(() { _pendingUsers = users; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatTimeAgo(Timestamp? timestamp) {
    if (timestamp == null) return 'some time ago';
    final dt = timestamp.toDate();
    final diff = DateTime.now().difference(dt);

    if (diff.inDays >= 2) return '${diff.inDays} days ago';
    if (diff.inDays == 1) return '1 day ago';
    if (diff.inHours >= 2) return '${diff.inHours} hours ago';
    if (diff.inHours == 1) return '1 hour ago';
    if (diff.inMinutes >= 2) return '${diff.inMinutes} minutes ago';
    if (diff.inMinutes == 1) return '1 minute ago';
    return 'just now';
  }

  Future<void> _updateUserStatus(String userId, String username, String newStatus) async {
    final res = await ApiService.updateUserStatus(userId, newStatus);
    if (mounted) {
      if (res['success'] == true) {
        try {
          await FirebaseFirestore.instance.collection('user_audit_logs').add({
            'username': username,
            'action': newStatus == 'approved' ? 'Account Approved' : 'Account Denied',
            'details': 'Admin changed account status to $newStatus.',
            'performed_by': ApiService.currentUser,
            'timestamp': FieldValue.serverTimestamp(),
            'expires_at': Timestamp.fromDate(DateTime.now().add(const Duration(days: 30))),
          });
        } catch (_) {}

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('User "$username" has been $newStatus.'), backgroundColor: const Color(kColorSuccess)),
        );
        _loadPendingUsers(); // Refresh the list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['error'] ?? 'Failed to update status.'), backgroundColor: const Color(kColorError)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final filteredUsers = query.isEmpty 
        ? _pendingUsers 
        : _pendingUsers.where((u) => (u['username'] ?? '').toString().toLowerCase().contains(query)).toList();

    return Scaffold(
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(
        title: const Text('Pending Approvals'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search pending requests...',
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
                              _pendingUsers.isNotEmpty ? Icons.search_off : Icons.person_add_disabled_outlined,
                              size: 80,
                              color: const Color(kColorAccent).withOpacity(0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _pendingUsers.isNotEmpty ? 'No Results Found' : 'No Pending Accounts',
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(kColorText)),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _pendingUsers.isNotEmpty ? 'Try adjusting your search terms.' : 'New user sign-ups will appear here.',
                              style: const TextStyle(fontSize: 16, color: Color(kColorText2)),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadPendingUsers,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: filteredUsers.length,
                          itemBuilder: (context, index) {
                            final user = filteredUsers[index];
                            final username = user['username'] ?? 'No Name';
                            final userId = user['id'] ?? '';
                            final createdAt = user['created_at'] as Timestamp?;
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
                                      child: Text(initial, style: TextStyle(color: avatarColor, fontWeight: FontWeight.bold)),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(username, style: const TextStyle(color: Color(kColorText), fontSize: 16, fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 2),
                                          Text('Requested ${_formatTimeAgo(createdAt)}', style: const TextStyle(color: Color(kColorText2), fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => _updateUserStatus(userId, username, 'denied'),
                                      child: const Text('Deny', style: TextStyle(color: Color(kColorError))),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      onPressed: () => _updateUserStatus(userId, username, 'approved'),
                                      style: ElevatedButton.styleFrom(backgroundColor: const Color(kColorSuccess), padding: const EdgeInsets.symmetric(horizontal: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                                      child: const Text('Allow', style: TextStyle(color: Colors.white)),
                                    ),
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