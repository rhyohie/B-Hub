import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Wireframe 1: Login and Role Selection (with account creation).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  /// Fields whose error may be shown. A field is added when the user leaves
  /// it, or when Sign In / Create Account is tapped, never while the user is
  /// still typing the first time.
  final Set<String> _touched = {};

  UserRole _role = UserRole.landlord;
  bool _registerMode = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _watchFocus(_nameFocus, 'name');
    _watchFocus(_emailFocus, 'email');
    _watchFocus(_passwordFocus, 'password');
  }

  void _watchFocus(FocusNode node, String field) {
    node.addListener(() {
      if (!node.hasFocus && mounted && !_touched.contains(field)) {
        setState(() => _touched.add(field));
      }
    });
  }

  String? _nameError() =>
      _nameController.text.trim().isEmpty ? 'Full name is required.' : null;

  String? _emailError() {
    final v = _emailController.text.trim();
    if (v.isEmpty) return 'Email is required.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _passwordError() {
    final v = _passwordController.text;
    if (v.isEmpty) return 'Password is required.';
    if (_registerMode && v.length < 6) return 'Use at least 6 characters.';
    return null;
  }

  /// The error is only returned once the field has been touched.
  String? _shown(String field, String? error) =>
      _touched.contains(field) ? error : null;

  @override
  void dispose() {
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _touched.addAll(const ['name', 'email', 'password']));
    final hasErrors =
        (_registerMode && _nameError() != null) ||
        _emailError() != null ||
        _passwordError() != null;
    if (hasErrors) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fix the highlighted fields.')),
      );
      return;
    }
    final auth = context.read<AuthService>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_registerMode) {
        await auth.register(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          role: _role,
        );
      } else {
        await auth.signIn(
          email: _emailController.text,
          password: _passwordController.text,
          role: _role,
        );
      }
    } catch (e) {
      if (mounted) {
        final message = authErrorMessage(e);
        setState(() => _error = message);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Blue brand header at the top of the screen.
  Widget _brandHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.of(context).padding.top + 40,
        24,
        72,
      ),
      decoration: const BoxDecoration(
        gradient: AppTheme.headerGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.apartment_rounded,
              size: 40,
              color: AppTheme.blue,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'BH Hub',
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Boarding house management made simple',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFD6E4F0), fontSize: 14),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            _brandHeader(context),
            // The form card overlaps the header by moving up 40 pixels.
            Transform.translate(
              offset: const Offset(0, -40),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1F102A43),
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Form(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _registerMode
                                  ? 'Create your account'
                                  : 'Welcome back',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _registerMode
                                  ? 'Choose your account type to get started.'
                                  : 'Sign in to manage or view your room.',
                              style: const TextStyle(color: AppTheme.muted),
                            ),
                            const SizedBox(height: 20),
                            SegmentedButton<UserRole>(
                              showSelectedIcon: false,
                              segments: const [
                                ButtonSegment(
                                  value: UserRole.landlord,
                                  icon: Icon(Icons.home_work_outlined),
                                  label: Text('Landlord'),
                                ),
                                ButtonSegment(
                                  value: UserRole.tenant,
                                  icon: Icon(Icons.person_outline),
                                  label: Text('Tenant'),
                                ),
                              ],
                              selected: {_role},
                              onSelectionChanged: _busy
                                  ? null
                                  : (selection) =>
                                        setState(() => _role = selection.first),
                            ),
                            const SizedBox(height: 18),
                            if (_registerMode) ...[
                              TextFormField(
                                controller: _nameController,
                                focusNode: _nameFocus,
                                textCapitalization: TextCapitalization.words,
                                onChanged: (_) => setState(() {}),
                                decoration: fieldDecoration(
                                  'Full name',
                                  icon: Icons.badge_outlined,
                                  errorText: _shown('name', _nameError()),
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextFormField(
                              controller: _emailController,
                              focusNode: _emailFocus,
                              keyboardType: TextInputType.emailAddress,
                              autocorrect: false,
                              onChanged: (_) => setState(() {}),
                              decoration: fieldDecoration(
                                'Email',
                                hint: 'name@example.com',
                                icon: Icons.mail_outline,
                                errorText: _shown('email', _emailError()),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passwordController,
                              focusNode: _passwordFocus,
                              obscureText: _hidePassword,
                              onChanged: (_) => setState(() {}),
                              decoration: fieldDecoration(
                                'Password',
                                icon: Icons.lock_outline,
                                errorText: _shown('password', _passwordError()),
                                suffix: IconButton(
                                  tooltip: _hidePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  icon: Icon(
                                    _hidePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () => setState(
                                    () => _hidePassword = !_hidePassword,
                                  ),
                                ),
                              ),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.overdueLight,
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusSmall,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.error_outline,
                                      size: 18,
                                      color: AppTheme.overdue,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: const TextStyle(
                                          color: AppTheme.overdue,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: _busy ? null : _submit,
                              child: _busy
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      _registerMode
                                          ? 'Create Account'
                                          : 'Sign In',
                                    ),
                            ),
                            const SizedBox(height: 6),
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => setState(() {
                                      _registerMode = !_registerMode;
                                      _error = null;
                                      _touched.clear();
                                    }),
                              child: Text(
                                _registerMode
                                    ? 'Already have an account? Sign in'
                                    : 'New to BH Hub? Create an account',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
