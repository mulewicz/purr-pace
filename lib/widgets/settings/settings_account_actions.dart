import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app/app_routes.dart';
import '../../providers/account/auth_provider.dart';
import '../../providers/calendar/calendar_data_provider.dart';
import '../../providers/settings/calendar_settings_provider.dart';
import '../../providers/settings/feature_settings_provider.dart';
import '../../providers/focus/focus_provider.dart';
import '../../repositories/account_local_store.dart';
import '../../session/account_data_scope.dart';
import '../../app/theme.dart';

Future<void> signOutFromSettings(BuildContext context) async {
  try {
    await context.read<AuthProvider>().signOut();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Could not sign out. Try again.'),
      ));
    }
    return;
  }
  if (!context.mounted) return;
  Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
}

Future<void> confirmLocalAccountDeletion(BuildContext context) async {
  final shouldDelete = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Clear this account’s local data?'),
      content: const Text(
        'This removes the current account’s profile, settings, calendar and focus data from this device. Other accounts, your Firebase account and Apple Health data are kept.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.red,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (shouldDelete != true || !context.mounted) return;
  try {
    await context.read<AuthProvider>().deleteLocalAccount();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Could not complete clearing local data. Try again.'),
      ));
    }
    return;
  }
  if (!context.mounted) return;
  Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
}

Future<void> importPreviousAccountData(BuildContext context) async {
  final store = context.read<AccountLocalStore>();
  final actions = context.read<AccountSessionActions>();
  final focus = context.read<FocusProvider>();
  final features = context.read<FeatureSettingsProvider>();
  final calendar = context.read<CalendarDataProvider>();
  final settings = context.read<CalendarSettingsProvider>();
  try {
    await Future.wait(
        [focus.flush(), features.flush(), calendar.flush(), settings.flush()]);
    if (!context.mounted) return;
    final available = await store.canImportLegacyData();
    if (!context.mounted) return;
    if (!available) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'There is no previous device data available for this account.'),
      ));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Import previous data?'),
        content: const Text(
            'Only import if this device’s older calendar and focus data belong to you. Existing data in this account will be kept. The previous data can only be assigned to one account.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Import')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await store.importLegacyData();
    if (context.mounted) actions.reload();
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Could not import previous data. Try again.'),
    ));
  }
}
