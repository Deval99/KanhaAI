import 'package:flutter/material.dart';

import '../models/kanha_models.dart';
import '../theme/vraj_theme.dart';
import '../ui/atoms/kanha_atoms.dart';
import '../ui/molecules/language_picker.dart';

enum _AuthMode { signUp, login, forgotPassword, resetPassword }

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.initialLang,
    required this.onRegister,
    required this.onLogin,
    required this.onForgotPassword,
    required this.onResetPassword,
  });

  final String initialLang;
  final Future<void> Function(String firstName, String lastName, String email, String password, String lang) onRegister;
  final Future<void> Function(String email, String password, String lang) onLogin;
  final Future<ForgotPasswordResult> Function(String email) onForgotPassword;
  final Future<String> Function(String email, String token, String newPassword) onResetPassword;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _resetToken = TextEditingController();
  final _confirmPassword = TextEditingController();

  late String _lang = widget.initialLang;
  _AuthMode _mode = _AuthMode.signUp;
  bool _saving = false;
  bool _obscure = true;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _password.dispose();
    _resetToken.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode mode, {String? notice}) {
    setState(() {
      _mode = mode;
      _error = null;
      _notice = notice;
    });
  }

  bool _isValidEmail(String v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _notice = null;
    });
    final email = _email.text.trim();
    if (!_isValidEmail(email)) {
      setState(() => _error = 'Please enter a valid email address.');
      return;
    }

    if (_mode == _AuthMode.signUp) {
      if (_first.text.trim().isEmpty || _last.text.trim().isEmpty) {
        setState(() => _error = 'Please enter your first and last name.');
        return;
      }
      if (_password.text.length < 6) {
        setState(() => _error = 'Password must be at least 6 characters.');
        return;
      }
    } else if (_mode == _AuthMode.login) {
      if (_password.text.isEmpty) {
        setState(() => _error = 'Please enter your password.');
        return;
      }
    } else if (_mode == _AuthMode.resetPassword) {
      if (_resetToken.text.trim().isEmpty) {
        setState(() => _error = 'Please enter your reset token.');
        return;
      }
      if (_password.text.length < 6) {
        setState(() => _error = 'New password must be at least 6 characters.');
        return;
      }
      if (_password.text != _confirmPassword.text) {
        setState(() => _error = 'Passwords do not match.');
        return;
      }
    }

    setState(() => _saving = true);
    try {
      switch (_mode) {
        case _AuthMode.signUp:
          await widget.onRegister(_first.text.trim(), _last.text.trim(), email, _password.text, _lang);
        case _AuthMode.login:
          await widget.onLogin(email, _password.text, _lang);
        case _AuthMode.forgotPassword:
          final res = await widget.onForgotPassword(email);
          if (!mounted) return;
          if (res.resetToken != null && res.resetToken!.isNotEmpty) {
            _resetToken.text = res.resetToken!;
          }
          _password.clear();
          _confirmPassword.clear();
          _switchMode(_AuthMode.resetPassword, notice: res.message);
        case _AuthMode.resetPassword:
          final msg = await widget.onResetPassword(email, _resetToken.text.trim(), _password.text);
          if (!mounted) return;
          _password.clear();
          _confirmPassword.clear();
          _resetToken.clear();
          _switchMode(_AuthMode.login, notice: msg);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _fieldDecoration({
    required String label,
    String? hint,
    IconData? icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: VrajColors.bg.withValues(alpha: 0.45),
      prefixIcon: icon != null ? Icon(icon, size: 19, color: VrajColors.muted) : null,
      prefixIconConstraints: const BoxConstraints(minWidth: 42, minHeight: 42),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: const TextStyle(fontSize: 13.5, color: VrajColors.muted),
      floatingLabelStyle: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: VrajColors.peacock,
      ),
      hintStyle: TextStyle(fontSize: 13.5, color: VrajColors.muted.withValues(alpha: 0.65)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: VrajColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: VrajColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: VrajColors.peacock, width: 1.5),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required TextInputAction textInputAction,
    List<String>? autofillHints,
    VoidCallback? onSubmitted,
  }) {
    return TextField(
      controller: controller,
      obscureText: _obscure,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      onSubmitted: onSubmitted != null ? (_) => onSubmitted() : null,
      decoration: _fieldDecoration(
        label: label,
        icon: Icons.lock_outline_rounded,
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
    );
  }

  String get _primaryLabel => switch (_mode) {
        _AuthMode.signUp => 'Begin with Kanha AI',
        _AuthMode.login => 'Sign In',
        _AuthMode.forgotPassword => 'Send Reset Token',
        _AuthMode.resetPassword => 'Reset Password',
      };

  String get _cardSubtitle => switch (_mode) {
        _AuthMode.signUp => 'Create your quiet space for daily reflection.',
        _AuthMode.login => 'Welcome back. Continue your Gita journey.',
        _AuthMode.forgotPassword => 'Enter your email to receive a reset token.',
        _AuthMode.resetPassword => 'Enter your token and choose a new password.',
      };

  @override
  Widget build(BuildContext context) {
    final isPrimaryAuth = _mode == _AuthMode.signUp || _mode == _AuthMode.login;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF6E9D2),
              VrajColors.bg,
              Color(0xFFFAF6EE),
            ],
            stops: [0.0, 0.36, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    LanguagePickerButton(
                      selectedCode: _lang,
                      onChanged: (code) => setState(() => _lang = code),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _BrandHeader(),
                          const SizedBox(height: 24),
                          Container(
                            decoration: BoxDecoration(
                              color: VrajColors.surface,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: VrajColors.border),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x12241C15),
                                  blurRadius: 28,
                                  offset: Offset(0, 12),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (isPrimaryAuth)
                                  _AuthTabBar(
                                    mode: _mode,
                                    onChanged: _switchMode,
                                  )
                                else
                                  _RecoveryHeader(
                                    title: _mode == _AuthMode.forgotPassword
                                        ? 'Forgot password'
                                        : 'Set new password',
                                    onBack: () => _switchMode(_AuthMode.login),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                                  child: AnimatedSize(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    alignment: Alignment.topCenter,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          _cardSubtitle,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: VrajColors.muted,
                                            height: 1.4,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        if (_notice != null) ...[
                                          _StatusBanner(
                                            message: _notice!,
                                            isError: false,
                                          ),
                                          const SizedBox(height: 14),
                                        ],
                                        if (_error != null) ...[
                                          _StatusBanner(
                                            message: _error!,
                                            isError: true,
                                          ),
                                          const SizedBox(height: 14),
                                        ],
                                        if (_mode == _AuthMode.signUp) ...[
                                          Row(
                                            children: [
                                              Expanded(
                                                child: TextField(
                                                  controller: _first,
                                                  textCapitalization: TextCapitalization.words,
                                                  textInputAction: TextInputAction.next,
                                                  autofillHints: const [AutofillHints.givenName],
                                                  decoration: _fieldDecoration(
                                                    label: 'First name',
                                                    icon: Icons.person_outline_rounded,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: TextField(
                                                  controller: _last,
                                                  textCapitalization: TextCapitalization.words,
                                                  textInputAction: TextInputAction.next,
                                                  autofillHints: const [AutofillHints.familyName],
                                                  decoration: _fieldDecoration(
                                                    label: 'Last name',
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                        ],
                                        TextField(
                                          controller: _email,
                                          keyboardType: TextInputType.emailAddress,
                                          autocorrect: false,
                                          textInputAction: _mode == _AuthMode.forgotPassword
                                              ? TextInputAction.done
                                              : TextInputAction.next,
                                          autofillHints: const [AutofillHints.email],
                                          onSubmitted: _mode == _AuthMode.forgotPassword
                                              ? (_) => _submit()
                                              : null,
                                          decoration: _fieldDecoration(
                                            label: 'Email',
                                            hint: 'you@example.com',
                                            icon: Icons.mail_outline_rounded,
                                          ),
                                        ),
                                        if (_mode == _AuthMode.resetPassword) ...[
                                          const SizedBox(height: 12),
                                          TextField(
                                            controller: _resetToken,
                                            autocorrect: false,
                                            textInputAction: TextInputAction.next,
                                            decoration: _fieldDecoration(
                                              label: 'Reset token',
                                              icon: Icons.key_outlined,
                                            ),
                                          ),
                                        ],
                                        if (_mode != _AuthMode.forgotPassword) ...[
                                          const SizedBox(height: 12),
                                          _buildPasswordField(
                                            controller: _password,
                                            label: _mode == _AuthMode.resetPassword
                                                ? 'New password'
                                                : 'Password',
                                            textInputAction: _mode == _AuthMode.resetPassword
                                                ? TextInputAction.next
                                                : TextInputAction.done,
                                            autofillHints: _mode == _AuthMode.login
                                                ? const [AutofillHints.password]
                                                : const [AutofillHints.newPassword],
                                            onSubmitted: _mode == _AuthMode.resetPassword
                                                ? null
                                                : _submit,
                                          ),
                                        ],
                                        if (_mode == _AuthMode.resetPassword) ...[
                                          const SizedBox(height: 12),
                                          _buildPasswordField(
                                            controller: _confirmPassword,
                                            label: 'Confirm new password',
                                            textInputAction: TextInputAction.done,
                                            autofillHints: const [AutofillHints.newPassword],
                                            onSubmitted: _submit,
                                          ),
                                        ],
                                        if (_mode == _AuthMode.login)
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: Padding(
                                              padding: const EdgeInsets.only(top: 4, bottom: 6),
                                              child: TextButton(
                                                onPressed: () => _switchMode(_AuthMode.forgotPassword),
                                                style: TextButton.styleFrom(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                                  minimumSize: Size.zero,
                                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                ),
                                                child: const Text(
                                                  'Forgot password?',
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: VrajColors.peacock,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                        else
                                          const SizedBox(height: 18),
                                        KanhaPrimaryButton(
                                          label: _primaryLabel,
                                          isLoading: _saving,
                                          onPressed: _submit,
                                        ),
                                        if (_mode == _AuthMode.forgotPassword) ...[
                                          const SizedBox(height: 8),
                                          Center(
                                            child: TextButton(
                                              onPressed: () => _switchMode(_AuthMode.resetPassword),
                                              child: const Text(
                                                'Already have a token? Enter it here',
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: VrajColors.peacock,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.verified_user_outlined, size: 14, color: VrajColors.tulsi),
                              SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Private & calm · Your details are never sent to AI.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 11.5, color: VrajColors.muted),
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
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                VrajColors.goldSoft,
                VrajColors.goldSoft.withValues(alpha: 0.0),
              ],
            ),
          ),
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF15677A),
                  VrajColors.peacock,
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: VrajColors.gold, width: 1.75),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2B0E4D5C),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: const Center(
              child: Text(
                '✦',
                style: TextStyle(fontSize: 32, color: VrajColors.goldSoft),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Kanha AI',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: VrajColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 20, height: 1, color: VrajColors.gold.withValues(alpha: 0.6)),
            const SizedBox(width: 8),
            const Text(
              'YOUR GITA COMPANION',
              style: TextStyle(
                fontSize: 11,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w700,
                color: VrajColors.gold,
              ),
            ),
            const SizedBox(width: 8),
            Container(width: 20, height: 1, color: VrajColors.gold.withValues(alpha: 0.6)),
          ],
        ),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'Calm, practical well-being guidance rooted in the Bhagavad Gita.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: VrajColors.muted,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

class _AuthTabBar extends StatelessWidget {
  const _AuthTabBar({
    required this.mode,
    required this.onChanged,
  });

  final _AuthMode mode;
  final ValueChanged<_AuthMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: VrajColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _AuthTabItem(
              label: 'Sign Up',
              selected: mode == _AuthMode.signUp,
              isLeft: true,
              onTap: () => onChanged(_AuthMode.signUp),
            ),
          ),
          Expanded(
            child: _AuthTabItem(
              label: 'Log In',
              selected: mode == _AuthMode.login,
              isLeft: false,
              onTap: () => onChanged(_AuthMode.login),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthTabItem extends StatelessWidget {
  const _AuthTabItem({
    required this.label,
    required this.selected,
    required this.isLeft,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isLeft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.only(
        topLeft: isLeft ? const Radius.circular(24) : Radius.zero,
        topRight: isLeft ? Radius.zero : const Radius.circular(24),
      ),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 15),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? VrajColors.peacock : VrajColors.muted,
                ),
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            height: 2.5,
            width: selected ? 68 : 0,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [VrajColors.peacock, VrajColors.gold],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecoveryHeader extends StatelessWidget {
  const _RecoveryHeader({
    required this.title,
    required this.onBack,
  });

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: VrajColors.border)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            tooltip: 'Back to sign in',
            icon: const Icon(Icons.arrow_back_rounded, size: 20, color: VrajColors.peacock),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: VrajColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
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
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
