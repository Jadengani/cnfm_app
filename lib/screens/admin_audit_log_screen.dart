import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../config/constants.dart';

class AdminAuditLogScreen extends StatefulWidget {
  const AdminAuditLogScreen({super.key});

  @override
  State<AdminAuditLogScreen> createState() => _AdminAuditLogScreenState();
}

class _AdminAuditLogScreenState extends State<AdminAuditLogScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Widget _getIconForAction(String action) {
    switch (action) {
      case 'Username Changed':
        return const Icon(Icons.edit_outlined, color: Color(kColorWarning), size: 28);
      case 'Password Changed':
      case 'Password Reset':
        return const Icon(Icons.lock_reset_outlined, color: Color(kColorAccent2), size: 28);
      case 'Account Approved':
        return const Icon(Icons.check_circle_outline, color: Color(kColorSuccess), size: 28);
      case 'Account Denied':
      case 'Access Revoked':
        return const Icon(Icons.do_not_disturb_on_outlined, color: Color(kColorError), size: 28);
      case 'Password Request Denied':
        return const Icon(Icons.thumb_down_outlined, color: Color(kColorError), size: 28);
      case 'add_room':
        return const Icon(Icons.add_home_outlined, color: Color(kColorText2), size: 28);
      case 'add_rack':
        return const Icon(Icons.add_to_photos_outlined, color: Color(kColorText2), size: 28);
      default:
        return const Icon(Icons.history_toggle_off, color: Color(kColorText2), size: 28);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(
        title: const Text('Account Audit Log'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search audit logs...',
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
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('user_audit_logs').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Color(kColorError))));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                var docs = (snapshot.data?.docs ?? []).toList();

                final query = _searchCtrl.text.trim().toLowerCase();
                if (query.isNotEmpty) {
                  docs = docs.where((doc) {
                    final d = doc.data();
                    final username = (d['username'] ?? '').toString().toLowerCase();
                    final action = (d['action'] ?? '').toString().toLowerCase();
                    final performedBy = (d['performed_by'] ?? '').toString().toLowerCase();
                    return username.contains(query) || action.contains(query) || performedBy.contains(query);
                  }).toList();
                }

                docs.sort((a, b) {
                  DateTime t1 = DateTime(2000);
                  DateTime t2 = DateTime(2000);
                  final dataA = a.data();
                  if (dataA['timestamp'] != null && dataA['timestamp'] is Timestamp) {
                    t1 = (dataA['timestamp'] as Timestamp).toDate();
                  }
                  final dataB = b.data();
                  if (dataB['timestamp'] != null && dataB['timestamp'] is Timestamp) {
                    t2 = (dataB['timestamp'] as Timestamp).toDate();
                  }
                  return t2.compareTo(t1); // Descending (newest first)
                });
                
                if (docs.isEmpty) {
                  final isSearching = _searchCtrl.text.trim().isNotEmpty;
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isSearching ? Icons.search_off : Icons.history,
                          size: 80,
                          color: const Color(kColorAccent).withOpacity(0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          isSearching ? 'No Results Found' : 'No Activity Yet',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(kColorText)),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isSearching ? 'Try adjusting your search terms.' : 'Account changes will appear here.',
                          style: const TextStyle(fontSize: 16, color: Color(kColorText2)),
                        ),
                      ],
                    ),
                  );
                }
                
                return ListView.builder(
                  itemCount: docs.length,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemBuilder: (context, index) {
                    final data = docs[index].data();
                    final username = data['username'] ?? 'Unknown User';
                    final action = data['action'] ?? 'Unknown Action';
                    final details = data['details'] ?? '';
                    final performedBy = data['performed_by'] ?? 'Unknown';
                    final timestamp = data['timestamp'] as Timestamp?;
                    
                    String dateStr = 'Unknown time';
                    if (timestamp != null) {
                      final dt = timestamp.toDate();
                      dateStr = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                    }
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _getIconForAction(action),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(action, style: const TextStyle(color: Color(kColorText), fontSize: 16, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 2),
                                      Text(dateStr, style: const TextStyle(color: Color(kColorText2), fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              details,
                              style: const TextStyle(color: Color(kColorText), fontSize: 14),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(kColorSurface2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'Target: $username | Performed by: $performedBy',
                                style: const TextStyle(color: Color(kColorText2), fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }
            ),
          ),
        ],
      ),
    );
  }
}