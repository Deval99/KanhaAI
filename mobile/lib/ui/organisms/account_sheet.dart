import 'package:flutter/material.dart';

import '../../models/kanha_models.dart';
import '../../theme/vraj_theme.dart';
import '../atoms/kanha_atoms.dart';
import '../molecules/language_picker.dart';

enum _SheetView { menu, editProfile, changePassword }

class AccountSheet extends StatefulWidget {
  const AccountSheet({
    super.key,
    required this.profile,
    required this.currentLang,
    required this.onSaveProfile,
    required this.onLangChange,
    required this.onChangePassword,
    required this.onLogout,
  });

  final UserProfile profile;
  final String currentLang;
  final Future<void> Function(String firstName, String lastName) onSaveProfile;
  final Future<void> Function(String lang) onLangChange;
  final Future<String> Function(String currentPassword, String newPassword) onChangePassword;
  final Future<void> Function() onLogout;

  @override
  State<AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<AccountSheet> {
  late final _first = TextEditingController(text: widget.profile.firstName);
  late final _last = TextEditingController(text: widget.profile.lastName);
  late final _email = TextEditingController(text: widget.profile.email);
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  late String _firstName = widget.profile.firstName;
  late String _lastName = widget.profile.lastName;
  late String _lang = widget.currentLang;

  _SheetView _view = _SheetView.menu;
  bool _saving = false;
  bool _obscure = true;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _openView(_SheetView view, {String? notice}) {
    setState(() {
      _view = view;
      _error = null;
      _notice = notice;
    });
  }

  String get _initials {
    final f = _firstName.trim().isNotEmpty ? _firstName.trim()[0] : '';
    final l = _lastName.trim().isNotEmpty ? _lastName.trim()[0] : '';
    final combined = '$f$l'.toUpperCase();
    return combined.isEmpty ? 'K' : combined;
  }

  Future<void> _submitProfile() async {
    final first = _first.text.trim();
    final last = _last.text.trim();
    setState(() {
      _error = null;
      _notice = null;
    });
    if (first.isEmpty || last.isEmpty) {
      setState(() => _error = 'Please enter both your first and last name.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSaveProfile(first, last);
      if (!mounted) return;
      setState(() {
        _firstName = first;
        _lastName = last;
      });
      _openView(_SheetView.menu, notice: 'Profile updated.');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickLanguage() async {
    final chosen = await showLanguagePickerSheet(context, selectedCode: _lang);
    if (chosen == null || chosen == _lang) return;
    setState(() {
      _lang = chosen;
      _error = null;
      _notice = null;
    });
    try {
      await widget.onLangChange(chosen);
      if (!mounted) return;
      final option = appLanguageByCode(chosen);
      setState(() => _notice = 'Language switched to ${option.nativeName}.');
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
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
      _openView(_SheetView.menu, notice: msg);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLangOption = appLanguageByCode(_lang);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: VrajColors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_view == _SheetView.menu) ...[
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF15677A), VrajColors.peacock],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: VrajColors.gold, width: 1.3),
                        ),
                        child: Text(
                          _initials,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: VrajColors.goldSoft,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$_firstName $_lastName'.trim(),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: VrajColors.ink,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.profile.email,
                              style: const TextStyle(fontSize: 12.5, color: VrajColors.muted),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'PROFILE SETTINGS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: VrajColors.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_notice != null) ...[
                    _SheetBanner(message: _notice!, isError: false),
                    const SizedBox(height: 10),
                  ],
                  if (_error != null) ...[
                    _SheetBanner(message: _error!, isError: true),
                    const SizedBox(height: 10),
                  ],
                  _SettingsOptionTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Edit Profile',
                    onTap: () {
                      _first.text = _firstName;
                      _last.text = _lastName;
                      _openView(_SheetView.editProfile);
                    },
                  ),
                  const SizedBox(height: 10),
                  _SettingsOptionTile(
                    icon: Icons.language_rounded,
                    title: 'Change Language',
                    subtitle: '${currentLangOption.nativeName} · ${currentLangOption.shortLabel}',
                    onTap: _pickLanguage,
                  ),
                  const SizedBox(height: 10),
                  _SettingsOptionTile(
                    icon: Icons.lock_reset_outlined,
                    title: 'Change Password',
                    onTap: () => _openView(_SheetView.changePassword),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () async {
                      Navigator.pop(context);
                      await widget.onLogout();
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18, color: VrajColors.muted),
                    label: const Text(
                      'Log Out',
                      style: TextStyle(color: VrajColors.muted, fontWeight: FontWeight.w600),
                    ),
                  ),
                ] else if (_view == _SheetView.editProfile) ...[
                  _SubViewHeader(
                    title: 'Edit Profile',
                    onBack: () => _openView(_SheetView.menu),
                  ),
                  const SizedBox(height: 12),
                  if (_error != null) ...[
                    _SheetBanner(message: _error!, isError: true),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _first,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'First name',
                      prefixIcon: Icon(Icons.person_outline_rounded, size: 19, color: VrajColors.muted),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _last,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submitProfile(),
                    decoration: const InputDecoration(
                      labelText: 'Last name',
                      prefixIcon: Icon(Icons.badge_outlined, size: 19, color: VrajColors.muted),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _email,
                    enabled: false,
                    style: const TextStyle(color: VrajColors.muted),
                    decoration: InputDecoration(
                      labelText: 'Email (cannot be changed)',
                      filled: true,
                      fillColor: VrajColors.surfaceAlt.withValues(alpha: 0.7),
                      prefixIcon: const Icon(Icons.mail_outline_rounded, size: 19, color: VrajColors.muted),
                      suffixIcon: const Icon(Icons.lock_outline_rounded, size: 17, color: VrajColors.muted),
                      disabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: VrajColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  KanhaPrimaryButton(
                    label: 'Save Changes',
                    isLoading: _saving,
                    onPressed: _submitProfile,
                  ),
                ] else ...[
                  _SubViewHeader(
                    title: 'Change Password',
                    onBack: () => _openView(_SheetView.menu),
                  ),
                  const SizedBox(height: 12),
                  if (_error != null) ...[
                    _SheetBanner(message: _error!, isError: true),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _current,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Current password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19, color: VrajColors.muted),
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Show password' : 'Hide password',
                        icon: Icon(
                          _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 19,
                          color: VrajColors.muted,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _next,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'New password',
                      prefixIcon: Icon(Icons.key_outlined, size: 19, color: VrajColors.muted),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirm,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submitPassword(),
                    decoration: const InputDecoration(
                      labelText: 'Confirm new password',
                      prefixIcon: Icon(Icons.key_outlined, size: 19, color: VrajColors.muted),
                    ),
                  ),
                  const SizedBox(height: 18),
                  KanhaPrimaryButton(
                    label: 'Update Password',
                    isLoading: _saving,
                    onPressed: _submitPassword,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsOptionTile extends StatelessWidget {
  const _SettingsOptionTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: VrajColors.bg.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: VrajColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: VrajColors.peacockSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: VrajColors.peacock),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: VrajColors.ink,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(fontSize: 12, color: VrajColors.muted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 20, color: VrajColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubViewHeader extends StatelessWidget {
  const _SubViewHeader({
    required this.title,
    required this.onBack,
  });

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onBack,
          tooltip: 'Back to Profile Settings',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.arrow_back_rounded, size: 20, color: VrajColors.peacock),
        ),
        const SizedBox(width: 4),
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: VrajColors.ink,
          ),
        ),
      ],
    );
  }
}

class _SheetBanner extends StatelessWidget {
  const _SheetBanner({
    required this.message,
    required this.isError,
  });

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final bg = isError ? VrajColors.lotusSoft : VrajColors.tulsiSoft;
    final fg = isError ? VrajColors.lotus : VrajColors.tulsi;
    final icon = isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
