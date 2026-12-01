import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_settings_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import 'auth_screen.dart';
import 'home_screens.dart';
import 'onboarding_wizard_screen.dart';

class AppGateway extends StatefulWidget {
  const AppGateway({super.key});

  @override
  State<AppGateway> createState() => _AppGatewayState();
}

class _AppGatewayState extends State<AppGateway> {
  String? _boundUserId;
  bool _hasBoundUser = false;
  bool _isBindingProfile = false;
  Object? _bindingError;
  int _bindingRevision = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = Provider.of<AuthProvider>(context);
    _bindUser(auth);
  }

  void _bindUser(AuthProvider auth) {
    if (auth.isLoading) return;
    final userId = auth.isAuthenticated ? auth.localUserId : null;
    if (_hasBoundUser && userId == _boundUserId) return;
    _hasBoundUser = true;
    _boundUserId = userId;
    _isBindingProfile = true;
    _bindingError = null;
    final revision = ++_bindingRevision;
    final email = auth.email;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || revision != _bindingRevision) return;
      try {
        await Future.wait([
          context.read<ProfileProvider>().setUser(userId: userId, email: email),
          context.read<AppSettingsProvider>().setUserId(userId),
        ]);
      } catch (error) {
        if (!mounted || revision != _bindingRevision) return;
        _bindingError = error;
      }
      if (!mounted || revision != _bindingRevision) return;
      setState(() => _isBindingProfile = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.isLoading || _isBindingProfile) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_bindingError != null) {
      return Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => setState(() {
              _hasBoundUser = false;
              // Trigger dependency binding again on the next frame.
              _bindingError = null;
              _bindUser(context.read<AuthProvider>());
            }),
            child: const Text('Could not load your profile. Tap to retry.'),
          ),
        ),
      );
    }
    if (!auth.isAuthenticated) return const AuthScreen();
    if (!auth.setupComplete) return const OnboardingWizardScreen();
    return const HomeScreen();
  }
}
