import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/constants.dart';
import '../main.dart';
import '../services/api_service.dart';
import 'signup_screen.dart';
import 'waiting_for_approval_screen.dart';
import '../services/app_state_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // --- STATE VARIABLES ---
  // Form controllers and state management for the UI
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _rememberMe = false;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // --- AUTHENTICATION LOGIC ---
  // Handles user login, status verification (approved/pending/denied), and routing
  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final username = _usernameCtrl.text.trim();
      final password = _passwordCtrl.text.trim();

      // Logic for database users
      final user = await ApiService.getUserForLogin(username);

      if (mounted) {
        setState(() => _isLoading = false);
        if (user == null || user['password'] != password) {
          // Wrong credentials
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid username or password.'), backgroundColor: Color(kColorError)));
        } else {
          final status = user['status'];
          if (status == 'approved') {
            // Successful login -> route to Dashboard (MainShell)
            ApiService.currentUser = user['username'];
            ApiService.isAdmin = user['is_admin'] ?? false;
            if (_rememberMe) await AppStateService().saveLogin(user['username'], user['is_admin'] ?? false);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Login successful!'), backgroundColor: Color(kColorSuccess)));
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainShell()));
          } else if (status == 'pending') {
            // Account not yet approved
            Navigator.push(context, MaterialPageRoute(builder: (_) => const WaitingForApprovalScreen()));
          } else if (status == 'denied') {
            // Account was denied by an admin
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your account application was denied by an administrator.'), backgroundColor: Color(kColorError)));
          } else {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account has an unknown status. Please contact support.'), backgroundColor: Color(kColorWarning)));
          }
        }
      }
    }
  }

  // --- FORGOT PASSWORD WORKFLOW ---
  // Opens a dialog for users to request a password reset or check the status of a previous request
  void _forgotPassword() {
    final TextEditingController usernameCtrl = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(kColorSurface),
          title: const Text('Password Reset', style: TextStyle(color: Color(kColorText))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter your username to request a temporary password, or check the status of an existing request.',
                style: TextStyle(color: Color(kColorText2)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: usernameCtrl,
                style: const TextStyle(color: Color(kColorText)),
                decoration: InputDecoration(
                  labelText: 'Username',
                  labelStyle: const TextStyle(color: Color(kColorText2)),
                  prefixIcon: const Icon(Icons.person, color: Color(kColorText2)),
                  filled: true,
                  fillColor: const Color(kColorBg),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
            ),
            TextButton(
              onPressed: isSubmitting ? null : () async {
                final username = usernameCtrl.text.trim();
                if (username.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a username to check status.'), backgroundColor: Color(kColorWarning)));
                  return;
                }

                setDialogState(() => isSubmitting = true);
                try {
                  final snap = await FirebaseFirestore.instance
                      .collection('password_reset_requests')
                      .where('username', isEqualTo: username)
                      .get();

                  if (context.mounted) {
                    if (snap.docs.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No requests found for this username.'), backgroundColor: Color(kColorWarning)));
                    } else {
                      final docs = snap.docs.toList();
                      docs.sort((a, b) {
                        DateTime t1 = DateTime(2000);
                        DateTime t2 = DateTime(2000);
                        if (a.data()['requestedAt'] != null && a.data()['requestedAt'] is Timestamp) t1 = (a.data()['requestedAt'] as Timestamp).toDate();
                        if (b.data()['requestedAt'] != null && b.data()['requestedAt'] is Timestamp) t2 = (b.data()['requestedAt'] as Timestamp).toDate();
                        return t2.compareTo(t1);
                      });

                      final status = docs.first.data()['status'];
                      if (status == 'pending') {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your request is still pending admin approval.'), backgroundColor: Color(kColorAccent)));
                      } else if (status == 'resolved') {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request approved! Please ask the admin for your temporary password.'), backgroundColor: Color(kColorSuccess)));
                      } else if (status == 'denied') {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your previous request was denied by the admin.'), backgroundColor: Color(kColorError)));
                      }
                    }
                  }
                } catch (e) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(kColorError)));
                } finally {
                  if (context.mounted) setDialogState(() => isSubmitting = false);
                }
              },
              child: const Text('Check Status', style: TextStyle(color: Color(kColorAccent2))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(kColorAccent)),
              onPressed: isSubmitting ? null : () async {
                final username = usernameCtrl.text.trim();
                if (username.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a username'), backgroundColor: Color(kColorError)));
                  return;
                }

                setDialogState(() => isSubmitting = true);
                try {
                  // Check if a pending request already exists to prevent spamming
                  final pendingSnap = await FirebaseFirestore.instance
                      .collection('password_reset_requests')
                      .where('username', isEqualTo: username)
                      .where('status', isEqualTo: 'pending')
                      .get();
                      
                  if (pendingSnap.docs.isNotEmpty) {
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You already have a pending request. Please wait for an admin.'), backgroundColor: Color(kColorWarning)));
                    setDialogState(() => isSubmitting = false);
                    return;
                  }

                  await FirebaseFirestore.instance.collection('password_reset_requests').add({
                    'username': username,
                    'status': 'pending',
                    'requestedAt': FieldValue.serverTimestamp(),
                  });
                  
                  if (context.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Password reset request sent to administrators.'),
                      backgroundColor: Color(kColorSuccess),
                    ));
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: const Color(kColorError)));
                  }
                } finally {
                  if (context.mounted) setDialogState(() => isSubmitting = false);
                }
              },
              child: isSubmitting 
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Submit', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Main Login UI
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.lock_person, size: 80, color: Color(kColorAccent)),
                  const SizedBox(height: 24),
                  const Text(
                    'Welcome Back',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(kColorText), fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Please sign in to continue',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(kColorText2), fontSize: 16),
                  ),
                  const SizedBox(height: 48),
                  
                  // Username Field
                  TextFormField(
                    controller: _usernameCtrl,
                    style: const TextStyle(color: Color(kColorText)),
                    decoration: InputDecoration(
                      labelText: 'Username',
                      labelStyle: const TextStyle(color: Color(kColorText2)),
                      prefixIcon: const Icon(Icons.person, color: Color(kColorText2)),
                      filled: true,
                      fillColor: const Color(kColorSurface),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                    validator: (value) => value == null || value.isEmpty ? 'Please enter your username' : null,
                  ),
                  const SizedBox(height: 16),
                  
                  // Password Field
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    style: const TextStyle(color: Color(kColorText)),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      labelStyle: const TextStyle(color: Color(kColorText2)),
                      prefixIcon: const Icon(Icons.lock, color: Color(kColorText2)),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off, color: const Color(kColorText2)),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                      filled: true,
                      fillColor: const Color(kColorSurface),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                    validator: (value) => value == null || value.isEmpty ? 'Please enter your password' : null,
                  ),
                  
                  // Remember Me & Forgot Password Row
                  Row(
                    children: [
                      Checkbox(
                        value: _rememberMe,
                        onChanged: (val) => setState(() => _rememberMe = val ?? false),
                        activeColor: const Color(kColorAccent),
                        side: const BorderSide(color: Color(kColorText2)),
                      ),
                      const Text('Remember Me', style: TextStyle(color: Color(kColorText2))),
                      const Spacer(),
                      TextButton(onPressed: _forgotPassword, child: const Text('Forgot Password?', style: TextStyle(color: Color(kColorAccent)))),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Login Button
                  ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(kColorAccent),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Login', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                  const SizedBox(height: 24),
                  
                  // Create Account Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Don't have an account?", style: TextStyle(color: Color(kColorText2))),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const SignupScreen()),
                          );
                        },
                        child: const Text(
                          'Create an account',
                          style: TextStyle(color: Color(kColorAccent), fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}