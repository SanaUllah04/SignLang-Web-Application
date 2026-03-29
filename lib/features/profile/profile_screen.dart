import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();

  // Password change controllers
  final _currentPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmNewPassCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _changingPass = false;

  String? _msg;

  User get _user => FirebaseAuth.instance.currentUser!;
  String get _uid => _user.uid;
  String get _email => _user.email ?? '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _contactCtrl.dispose();
    _currentPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmNewPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _msg = null;
    });

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(_uid).get();
      final data = doc.data() ?? {};

      _nameCtrl.text = (data['name'] ?? '') as String;
      _addressCtrl.text = (data['address'] ?? '') as String;
      _contactCtrl.text = (data['contact'] ?? '') as String;
    } catch (e) {
      _msg = 'Load failed: $e';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    setState(() {
      _saving = true;
      _msg = null;
    });

    try {
      await FirebaseFirestore.instance.collection('users').doc(_uid).set({
        'email': _email,
        'name': _nameCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'contact': _contactCtrl.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      setState(() => _msg = 'Saved successfully.');
    } catch (e) {
      setState(() => _msg = 'Save failed: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changePassword() async {
    final current = _currentPassCtrl.text;
    final newPass = _newPassCtrl.text;
    final confirm = _confirmNewPassCtrl.text;

    if (current.isEmpty || newPass.isEmpty || confirm.isEmpty) {
      setState(() => _msg = 'Fill all password fields.');
      return;
    }
    if (newPass != confirm) {
      setState(() => _msg = 'New passwords do not match.');
      return;
    }
    if (newPass.length < 6) {
      setState(() => _msg = 'New password must be at least 6 characters.');
      return;
    }

    setState(() {
      _changingPass = true;
      _msg = null;
    });

    try {
      // Re-authenticate (required by Firebase for sensitive actions)
      final cred = EmailAuthProvider.credential(email: _email, password: current);
      await _user.reauthenticateWithCredential(cred);

      await _user.updatePassword(newPass);

      _currentPassCtrl.clear();
      _newPassCtrl.clear();
      _confirmNewPassCtrl.clear();

      if (!mounted) return;
      setState(() => _msg = 'Password changed successfully.');
    } on FirebaseAuthException catch (e) {
      // Common cases: wrong-password, requires-recent-login
      setState(() => _msg = 'Password change failed: ${e.code}');
    } catch (e) {
      setState(() => _msg = 'Password change failed: $e');
    } finally {
      if (mounted) setState(() => _changingPass = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile Management')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    children: [
                      TextFormField(
                        initialValue: _email,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Email (cannot be changed)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Address',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _contactCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Contact Info',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (_msg != null) ...[
                        Text(_msg!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                      ],

                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _saving ? null : _saveProfile,
                          child: _saving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('Save Changes'),
                        ),
                      ),

                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _saving ? null : _loadProfile,
                        child: const Text('Reload'),
                      ),

                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 12),

                      const Text(
                        'Change Password',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: _currentPassCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Current Password',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _newPassCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'New Password',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _confirmNewPassCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Confirm New Password',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),

                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _changingPass ? null : _changePassword,
                          child: _changingPass
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('Change Password'),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
