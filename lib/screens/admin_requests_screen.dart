import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/constants.dart';
import '../services/api_service.dart';

class AdminRequestsScreen extends StatefulWidget {
  const AdminRequestsScreen({super.key});

  @override
  State<AdminRequestsScreen> createState() => _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends State<AdminRequestsScreen> with SingleTickerProviderStateMixin {
  final Set<String> _processingIds = {};
  final TextEditingController _searchCtrl = TextEditingController();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _tabController.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pending Password Requests'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'PENDING'),
            Tab(text: 'RESOLVED'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRequestsList('pending'),
          _buildRequestsList('resolved'),
        ],
      ),
    );
  }

  Widget _buildRequestsList(String status) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search by username...',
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
            stream: FirebaseFirestore.instance
                .collection('password_reset_requests')
                .where('status', isEqualTo: status)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              var docs = (snapshot.data?.docs ?? []).toList();
              
              final query = _searchCtrl.text.trim().toLowerCase();
              if (query.isNotEmpty) {
                docs = docs.where((doc) => (doc.data()['username'] ?? '').toString().toLowerCase().contains(query)).toList();
              }

              docs.sort((a, b) {
                DateTime t1 = DateTime(2000);
                DateTime t2 = DateTime(2000);
                final dataA = a.data();
                if (dataA['requestedAt'] != null && dataA['requestedAt'] is Timestamp) {
                  t1 = (dataA['requestedAt'] as Timestamp).toDate();
                }
                final dataB = b.data();
                if (dataB['requestedAt'] != null && dataB['requestedAt'] is Timestamp) {
                  t2 = (dataB['requestedAt'] as Timestamp).toDate();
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
                        isSearching ? Icons.search_off : (status == 'pending' ? Icons.check_circle_outline : Icons.history),
                        size: 80,
                        color: const Color(kColorAccent).withOpacity(0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isSearching ? 'No Results Found' : (status == 'pending' ? 'All caught up!' : 'No Resolved Requests'),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(kColorText)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isSearching ? 'Try adjusting your search terms.' : (status == 'pending' ? 'No pending password reset requests.' : 'Approved requests will appear here.'),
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
                  final doc = docs[index];
                  final data = doc.data();
                  final username = data['username'] ?? 'Unknown User';
                  final initial = username.isNotEmpty ? username[0].toUpperCase() : '?';
                  final avatarColor = Colors.primaries[username.hashCode % Colors.primaries.length];

                  if (status == 'pending') {
                    final requestedAt = data['requestedAt'] as Timestamp?;
                    return _buildPendingItem(doc, username, requestedAt, initial, avatarColor);
                  } else {
                    return _buildResolvedItem(doc, username, initial, avatarColor);
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPendingItem(DocumentSnapshot doc, String username, Timestamp? requestedAt, String initial, Color avatarColor) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: avatarColor.withOpacity(0.2),
          child: Text(initial, style: TextStyle(color: avatarColor, fontWeight: FontWeight.bold)),
        ),
        title: Text(username),
        subtitle: Text('Requested ${_formatTimeAgo(requestedAt)}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: _processingIds.contains(doc.id) ? null : () => _denyRequest(doc.id, username, context),
              child: const Text('Deny', style: TextStyle(color: Color(kColorError))),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _processingIds.contains(doc.id) ? null : () => _resolveAndGeneratePassword(doc.id, username, context),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(kColorSuccess)),
              child: _processingIds.contains(doc.id)
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Approve', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResolvedItem(DocumentSnapshot doc, String username, String initial, Color avatarColor) {
    final data = doc.data() as Map<String, dynamic>;
    final tempPassword = data['assignedPassword'] ?? 'N/A';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: avatarColor.withOpacity(0.2),
          child: Text(initial, style: TextStyle(color: avatarColor, fontWeight: FontWeight.bold)),
        ),
        title: Text(username),
        subtitle: Row(
          children: [
            const Text('Temp Pass: ', style: TextStyle(color: Color(kColorText2))),
            Expanded(
              child: SelectableText(
                tempPassword,
                style: const TextStyle(color: Color(kColorSuccess), fontWeight: FontWeight.bold),
                maxLines: 1,
              ),
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.copy_outlined, size: 20, color: Color(kColorText2)),
          tooltip: 'Copy Password',
          onPressed: tempPassword == 'N/A' ? null : () {
            Clipboard.setData(ClipboardData(text: tempPassword));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Password copied to clipboard!')),
            );
          },
        ),
      ),
    );
  }

  Future<void> _resolveAndGeneratePassword(String docId, String username, BuildContext context) async {
    final String tempPassword = 'Temp${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}!';

    setState(() => _processingIds.add(docId));

    try {
      // 1. Find user and update their password in the users collection
      final userSnap = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();
          
      if (userSnap.docs.isNotEmpty) {
        await userSnap.docs.first.reference.update({'password': tempPassword});
      }

      // 2. Update the request document so it is no longer 'pending'
      await FirebaseFirestore.instance
          .collection('password_reset_requests')
          .doc(docId)
          .update({
            'status': 'resolved',
            'assignedPassword': tempPassword,
          });

      // Log the password generation
      await FirebaseFirestore.instance.collection('user_audit_logs').add({
        'username': username,
        'action': 'Password Reset',
        'details': 'Admin generated a temporary password.',
        'performed_by': ApiService.currentUser,
        'timestamp': FieldValue.serverTimestamp(),
        'expires_at': Timestamp.fromDate(DateTime.now().add(const Duration(days: 30))),
      });

      if (context.mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Password Generated'),
            content: SelectableText(
              'The password for "$username" has been reset.\n\n'
              'Temporary Password: $tempPassword\n\n'
              'Please copy and share this with the user.',
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: tempPassword));
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('Password copied to clipboard!')),
                    );
                  }
                },
                child: const Text('Copy Password'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update request: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _processingIds.remove(docId));
      }
    }
  }

  Future<void> _denyRequest(String docId, String username, BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(kColorSurface),
        title: const Text('Deny Request?', style: TextStyle(color: Color(kColorText))),
        content: Text('Are you sure you want to deny the password reset request for "$username"?', style: const TextStyle(color: Color(kColorText2))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: Color(kColorText2)))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Deny', style: TextStyle(color: Color(kColorError), fontWeight: FontWeight.bold))),
        ],
      )
    );

    if (confirm != true) return;

    setState(() => _processingIds.add(docId));
    try {
      await FirebaseFirestore.instance.collection('password_reset_requests').doc(docId).update({
        'status': 'denied',
      });
      
      // Log the denial
      await FirebaseFirestore.instance.collection('user_audit_logs').add({
        'username': username,
        'action': 'Password Request Denied',
        'details': 'Admin denied the password reset request.',
        'performed_by': ApiService.currentUser,
        'timestamp': FieldValue.serverTimestamp(),
        'expires_at': Timestamp.fromDate(DateTime.now().add(const Duration(days: 30))),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request denied.'), backgroundColor: Color(kColorSuccess)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to deny request: $e'), backgroundColor: const Color(kColorError)));
      }
    } finally {
      if (mounted) {
        setState(() => _processingIds.remove(docId));
      }
    }
  }
}