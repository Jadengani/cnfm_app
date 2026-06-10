import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/constants.dart';
import 'login_screen.dart';
import '../services/api_service.dart';
import 'signup_screen.dart';
import 'pending_approvals_screen.dart';
import 'approved_users_screen.dart';
import 'admin_requests_screen.dart';
import 'admin_audit_log_screen.dart';
import '../services/app_state_service.dart';
import '../app_drawer.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _usernameCtrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _usernameCtrl = TextEditingController(text: ApiService.currentUser);
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      
      final oldUsername = ApiService.currentUser;
      final newUsername = _usernameCtrl.text.trim();

      if (oldUsername != newUsername) {
        try {
          final userSnap = await FirebaseFirestore.instance.collection('users').where('username', isEqualTo: oldUsername).limit(1).get();
          if (userSnap.docs.isNotEmpty) {
            await userSnap.docs.first.reference.update({'username': newUsername});
          }
          await FirebaseFirestore.instance.collection('user_audit_logs').add({
            'username': newUsername,
            'action': 'Username Changed',
            'details': 'Changed username from "$oldUsername" to "$newUsername".',
            'performed_by': newUsername,
            'timestamp': FieldValue.serverTimestamp(),
            'expires_at': Timestamp.fromDate(DateTime.now().add(const Duration(days: 30))),
          });
        } catch (_) {}
      }
      
      if (mounted) {
        ApiService.currentUser = newUsername;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: Color(kColorSuccess)),
        );
      }
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final oldPasswordCtrl = TextEditingController();
    final newPasswordCtrl = TextEditingController();
    final confirmPasswordCtrl = TextEditingController();
    bool obscureOld = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(kColorSurface),
          title: const Text('Change Password', style: TextStyle(color: Color(kColorText))),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: oldPasswordCtrl,
                  obscureText: obscureOld,
                  style: const TextStyle(color: Color(kColorText)),
                  decoration: InputDecoration(
                    labelText: 'Old Password',
                    suffixIcon: IconButton(
                      icon: Icon(obscureOld ? Icons.visibility : Icons.visibility_off, color: const Color(kColorText2)),
                      onPressed: () => setDialogState(() => obscureOld = !obscureOld),
                    ),
                  ),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: newPasswordCtrl,
                  obscureText: obscureNew,
                  style: const TextStyle(color: Color(kColorText)),
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    suffixIcon: IconButton(
                      icon: Icon(obscureNew ? Icons.visibility : Icons.visibility_off, color: const Color(kColorText2)),
                      onPressed: () => setDialogState(() => obscureNew = !obscureNew),
                    ),
                  ),
                  validator: (v) => v == null || v.length < 6 ? 'Minimum 6 characters' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: confirmPasswordCtrl,
                  obscureText: obscureConfirm,
                  style: const TextStyle(color: Color(kColorText)),
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    suffixIcon: IconButton(
                      icon: Icon(obscureConfirm ? Icons.visibility : Icons.visibility_off, color: const Color(kColorText2)),
                      onPressed: () => setDialogState(() => obscureConfirm = !obscureConfirm),
                    ),
                  ),
                  validator: (v) => v != newPasswordCtrl.text ? 'Passwords do not match' : null,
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
              style: ElevatedButton.styleFrom(backgroundColor: const Color(kColorAccent)),
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final oldPassword = oldPasswordCtrl.text.trim();
                  final newPassword = newPasswordCtrl.text.trim();
                  
                  // Always ask for confirmation before submitting
                  final confirm = await showDialog<bool>(
                    context: ctx,
                    builder: (confirmCtx) => AlertDialog(
                      backgroundColor: const Color(kColorSurface),
                      title: const Text('Confirm', style: TextStyle(color: Color(kColorText))),
                      content: const Text('Are you sure you want to change your password?', style: TextStyle(color: Color(kColorText2))),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(confirmCtx, false), child: const Text('No', style: TextStyle(color: Color(kColorText2)))),
                        TextButton(onPressed: () => Navigator.pop(confirmCtx, true), child: const Text('Yes', style: TextStyle(color: Color(kColorAccent), fontWeight: FontWeight.bold))),
                      ],
                    )
                  );
                  
                  if (confirm == true) {
                    Navigator.pop(ctx); // Close the password dialog
                    _changePassword(oldPassword, newPassword);
                  }
                }
              },
              child: const Text('Change', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changePassword(String oldPassword, String newPassword) async {
    setState(() => _isLoading = true);
    final res = await ApiService.changePassword(ApiService.currentUser, oldPassword, newPassword);
    
    if (res['success'] == true) {
      try {
        await FirebaseFirestore.instance.collection('user_audit_logs').add({
          'username': ApiService.currentUser,
          'action': 'Password Changed',
          'details': 'User updated their password.',
          'performed_by': ApiService.currentUser,
          'timestamp': FieldValue.serverTimestamp(),
          'expires_at': Timestamp.fromDate(DateTime.now().add(const Duration(days: 30))),
        });
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password updated successfully!'), backgroundColor: Color(kColorSuccess)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['error'] ?? 'Failed to update password.'), backgroundColor: const Color(kColorError)));
    }
  }

  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(kColorSurface),
        title: const Text('Sign Out', style: TextStyle(color: Color(kColorText))),
        content: const Text('Are you sure you want to sign out?', style: TextStyle(color: Color(kColorText2))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(kColorError)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AppStateService().clearLogin();
      if (!context.mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(currentScreen: AppScreen.settings),
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 24),

            // Group related settings into cards for a cleaner look
            _buildSectionTitle('Profile Settings'),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _usernameCtrl,
                      style: const TextStyle(color: Color(kColorText)),
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) => v == null || v.isEmpty ? 'Username cannot be empty' : null,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: _isLoading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Save Changes', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            _buildSectionTitle('Security'),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: _buildTile(Icons.lock_reset_outlined, 'Change Password', _showChangePasswordDialog),
            ),

            // Admin Dashboard Segment
            if (ApiService.isAdmin) ...[
              const SizedBox(height: 24),
              _buildSectionTitle('Admin Dashboard'),
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _buildTile(Icons.person_add_outlined, 'Create User Account', () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const SignupScreen()));
                    }),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    _buildTile(Icons.pending_actions_outlined, 'Pending Approvals', () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const PendingApprovalsScreen()));
                    }),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    _buildTile(Icons.people_alt_outlined, 'Approved Users', () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const ApprovedUsersScreen()));
                    }),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    _buildTile(Icons.password_outlined, 'Password Requests', () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminRequestsScreen()));
                    }),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    _buildTile(Icons.manage_accounts_outlined, 'Account Audit Log', () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminAuditLogScreen()));
                    }),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 32),
            OutlinedButton.icon(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout),
              label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(kColorError),
                side: BorderSide(color: const Color(kColorError).withOpacity(0.5)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    final String initial = ApiService.currentUser.isNotEmpty ? ApiService.currentUser[0].toUpperCase() : '?';
    final Color avatarColor = Colors.primaries[ApiService.currentUser.hashCode % Colors.primaries.length];

    return Column(
      children: [
        CircleAvatar(
          radius: 48,
          backgroundColor: avatarColor.withOpacity(0.2),
          child: Text(
            initial,
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: avatarColor,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(kColorSuccess).withOpacity(0.2),
            borderRadius: const BorderRadius.all(Radius.circular(8)),
          ),
          child: Text(
            ApiService.isAdmin ? 'Administrator' : 'Standard User',
            style: const TextStyle(color: Color(kColorSuccess), fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 12),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(kColorText2),
          fontSize: 13,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildTile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: const Color(kColorText2)),
      title: Text(title, style: const TextStyle(color: Color(kColorText))),
      trailing: const Icon(Icons.chevron_right, color: Color(kColorText2)),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}