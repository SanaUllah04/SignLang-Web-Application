import 'package:flutter/material.dart';
import 'auth_service.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _auth = AuthService();
  bool _loading = false;
  String? _msg;

  Future<void> _resend() async {
    setState(() {
      _loading = true;
      _msg = null;
    });

    try {
      await _auth.resendVerificationEmail();
      setState(() => _msg = 'Verification email resent (check Spam too).');
    } catch (e) {
      setState(() => _msg = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _iVerifiedRefresh() async {
    setState(() {
      _loading = true;
      _msg = null;
    });

    try {
      await _auth.refreshUser();
      // AuthGate will re-run; if verified it will go to Home.
      setState(() => _msg = 'Refreshed. If verified, you will be redirected.');
    } catch (e) {
      setState(() => _msg = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _signOut() async {
    await _auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final email = _auth.currentUser()?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Verify Email')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'A verification email was sent to:\n$email',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Open the email and click the verification link.\nThen come back and press “I verified, refresh”.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),

                if (_msg != null) ...[
                  Text(_msg!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                ],

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _iVerifiedRefresh,
                    child: _loading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('I verified, refresh'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _loading ? null : _resend,
                    child: const Text('Resend verification email'),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _loading ? null : _signOut,
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
