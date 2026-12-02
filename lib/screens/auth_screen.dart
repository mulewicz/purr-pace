import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../session/visualisation.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isRegistering = false;
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !(_formKey.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    final error = _isRegistering
        ? await auth.register(
            email: _emailController.text,
            password: _passwordController.text,
          )
        : await auth.signIn(
            email: _emailController.text,
            password: _passwordController.text,
          );
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _error = error;
    });
  }

  void _toggleMode() {
    setState(() {
      _isRegistering = !_isRegistering;
      _error = null;
    });
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Enter your email first.');
      return;
    }
    final error =
        await context.read<AuthProvider>().sendPasswordReset(email: email);
    if (!mounted) return;
    setState(() {
      _error = error ?? 'Password-reset email sent. Check your inbox.';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF0F1F3),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ClipRect(
                        child: Align(
                          widthFactor: 1,
                          heightFactor: .58,
                          child: Image.asset(
                            'assets/placeholders/purrpace.png',
                            width: 190,
                            cacheWidth: 570,
                            semanticLabel: 'Purr & Pace',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Your health, clearly organised.',
                      style: TextStyle(color: Color(0xFF686B73), fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _isSubmitting
                          ? null
                          : () => Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (context) => Visualisation(
                                    onExit: () => Navigator.of(context).pop(),
                                  ),
                                ),
                              ),
                      icon: const Icon(Icons.visibility_outlined),
                      label: const Text('Visualisation'),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      height: 220,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E4E7),
                        borderRadius: BorderRadius.circular(32),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        'assets/placeholders/kot1.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _isRegistering
                                  ? 'Create your space'
                                  : 'Welcome back',
                              style: const TextStyle(
                                color: Colors.black,
                                fontSize: 23,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.6,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isRegistering
                                  ? 'Set up your profile once. We will remember it here.'
                                  : 'Sign in to continue where you left off.',
                              style: const TextStyle(
                                  color: Colors.black54, fontSize: 12),
                            ),
                            const SizedBox(height: 18),
                            _AuthField(
                              controller: _emailController,
                              label: 'Email',
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) =>
                                  value != null && value.contains('@')
                                      ? null
                                      : 'Enter a valid email address.',
                            ),
                            const SizedBox(height: 12),
                            _AuthField(
                              controller: _passwordController,
                              label: 'Password',
                              obscureText: _obscurePassword,
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword),
                                icon: Icon(_obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined),
                              ),
                              validator: (value) =>
                                  value != null && value.length >= 8
                                      ? null
                                      : 'Use at least 8 characters.',
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Text(_error!,
                                  style: const TextStyle(
                                      color: Colors.black, fontSize: 12)),
                            ],
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 52,
                              child: FilledButton(
                                onPressed: _isSubmitting ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.black,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16)),
                                ),
                                child: _isSubmitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2),
                                      )
                                    : Text(_isRegistering
                                        ? 'CREATE ACCOUNT'
                                        : 'SIGN IN'),
                              ),
                            ),
                            TextButton(
                              onPressed: _isSubmitting ? null : _toggleMode,
                              child: Text(
                                _isRegistering
                                    ? 'I already have an account'
                                    : 'Create an account',
                                style: const TextStyle(color: Colors.black),
                              ),
                            ),
                            if (!_isRegistering)
                              TextButton(
                                onPressed:
                                    _isSubmitting ? null : _resetPassword,
                                child: const Text(
                                  'Forgot password?',
                                  style: TextStyle(color: Colors.black54),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Account credentials are stored securely on this device.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF686B73), fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.controller,
    required this.label,
    required this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?) validator;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        validator: validator,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: const Color(0xFFF1F1F1),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      );
}
