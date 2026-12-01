import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_settings_provider.dart';
import 'health_day_boundary.dart';
import '../providers/auth_provider.dart';
import '../providers/calendar_data_provider.dart';
import '../providers/calendar_settings_provider.dart';
import '../providers/feature_settings_provider.dart';
import '../providers/focus_provider.dart';
import '../providers/health_provider.dart';
import '../providers/profile_provider.dart';
import '../repositories/account_local_store.dart';

class AccountSessionActions {
  const AccountSessionActions({required this.reload});
  final VoidCallback reload;
}

/// Replaces both data and Navigator on an account change. No provider from the
/// previous account, open dialog, or route can be reused by the next session.
class AccountDataScope extends StatefulWidget {
  const AccountDataScope({required this.child, super.key});
  final Widget child;

  @override
  State<AccountDataScope> createState() => _AccountDataScopeState();
}

class _AccountDataScopeState extends State<AccountDataScope> {
  int _revision = 0;

  @override
  Widget build(BuildContext context) => Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final userId = auth.isAuthenticated ? auth.localUserId : null;
          return MultiProvider(
            key: ValueKey((userId, auth.dataRevision, _revision)),
            providers: [
              Provider(
                  create: (_) => userId == null
                      ? AccountLocalStore.guest()
                      : AccountLocalStore(userId: userId)),
              Provider(
                  create: (_) => AccountSessionActions(reload: () {
                        if (mounted &&
                            context.read<AuthProvider>().localUserId ==
                                userId) {
                          setState(() => _revision++);
                        }
                      })),
              ChangeNotifierProvider(
                  create: (context) =>
                      HealthProvider(store: context.read<AccountLocalStore>())),
              ChangeNotifierProvider(
                  create: (context) =>
                      FocusProvider(store: context.read<AccountLocalStore>())),
              ChangeNotifierProvider(
                  create: (context) => FeatureSettingsProvider(
                      store: context.read<AccountLocalStore>())),
              ChangeNotifierProvider(create: (_) => ProfileProvider()),
              ChangeNotifierProvider(
                  create: (context) => CalendarSettingsProvider(
                      store: context.read<AccountLocalStore>())),
              ChangeNotifierProvider(
                  create: (_) => AppSettingsProvider(userId: userId)),
              ChangeNotifierProvider(
                  create: (context) => CalendarDataProvider(
                      store: context.read<AccountLocalStore>())),
            ],
            child: HealthDayBoundary(child: widget.child),
          );
        },
      );
}
