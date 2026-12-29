import 'package:flutter/material.dart';

import '../../models/kanha_models.dart';
import '../../theme/vraj_theme.dart';
import '../atoms/kanha_atoms.dart';

class AccountSheet extends StatefulWidget {
  const AccountSheet({
    super.key,
    required this.profile,
    required this.onChangePassword,
    required this.onLogout,
  });

  final UserProfile profile;
  final Future<String> Function(String currentPassword, String newPassword) onChangePassword;
  final Future<void> Function() onLogout;

  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<AccountSheet> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _showReset = false;
  bool _saving = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submitPassword() async {
    setState(() {
      _error = null;
      _notice = null;
    });
    if (_current.text.isEmpty || _next.text.length < 6) {
      setState(() => _error = 'Enter your current password and a new password (6+ chars).');
      return;
    }
    if (_next.text != _confirm.text) {
      setState(() => _error = 'New passwords do not match.');
      return;
    }
    setState(() => _saving = true);
    try {
      final msg = await widget.onChangePassword(_current.text, _next.text);
      if (!mounted) return;
      _current.clear();
      _next.clear();
      _confirm.clear();
      setState(() {
        _notice = msg;
        _showReset = false;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.profile.firstName} ${widget.profile.lastName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: VrajColors.ink),
            ),
            const SizedBox(height: 2),
            Text(widget.profile.email, style: const TextStyle(fontSize: 13, color: VrajColors.muted)),
            const SizedBox(height: 16),
            if (_notice != null) ...[
              Text(_notice!, style: const TextStyle(fontSize: 13, color: VrajColors.tulsi, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
            ],
            if (_error != null) ...[
              Text(_error!, style: TextStyle(fontSize: 13, color: Colors.red.shade700, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
            ],
            if (!_showReset)
              OutlinedButton.icon(
                onPressed: () => setState(() => _showReset = true),
                icon: const Icon(Icons.lock_reset_outlined),
                label: const Text('Reset / Change Password'),
              )
            else ...[
              TextField(controller: _current, obscureText: true, decoration: const InputDecoration(labelText: 'Current password')),
              const SizedBox(height: 10),
              TextField(controller: _next, obscureText: true, decoration: const InputDecoration(labelText: 'New password')),
              const SizedBox(height: 10),
              TextField(controller: _confirm, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm new password')),
              const SizedBox(height: 12),
              KanhaPrimaryButton(label: 'Update Password', isLoading: _saving, onPressed: _submitPassword),
            ],
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: () async {
                Navigator.pop(context);
                await widget.onLogout();
              },
              icon: const Icon(Icons.logout, color: VrajColors.muted),
              label: const Text('Log Out', style: TextStyle(color: VrajColors.muted)),
            ),
          ],
        ),
      ),
    );
  }
}
