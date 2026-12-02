import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../widgets/settings/settings_components.dart';
import '../widgets/settings/personal_data_form.dart';
import '../widgets/settings/profile_choices.dart';
import '../widgets/settings/module_settings.dart';
import '../widgets/settings/preference_settings.dart';
import '../widgets/settings/data_source_settings.dart';
import '../widgets/settings/settings_account_actions.dart';
import '../providers/app_settings_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/calendar_settings_provider.dart';
import '../providers/feature_settings_provider.dart';
import '../providers/health_provider.dart';
import '../providers/profile_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/health_storage_status.dart';
import '../widgets/storage_retry_notice.dart';
import '../widgets/health_targets_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();
    final features = context.watch<FeatureSettingsProvider>();
    final calendars = context.watch<CalendarSettingsProvider>();
    final preferences = context.watch<AppSettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final health = context.watch<HealthProvider>();
    final enabledModules = [
      features.periodTrackerEnabled,
      features.sleepEnabled,
      features.workoutHistoryEnabled,
      features.insightsEnabled,
    ].where((value) => value).length;

    return AppPage(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      bottomNavigationBar: HealthBottomNav(
        onHome: () => Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.home,
          (_) => false,
        ),
        onCenter: () => Navigator.pushNamed(context, AppRoutes.healthMetrics),
        onProfile: () => Navigator.pushNamed(context, AppRoutes.profile),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DetailTopBar(),
            const SizedBox(height: 20),
            Text('Control center',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            const Text(
              'Your profile, health experience and app preferences.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 24),
            const HealthStorageStatus(),
            StorageRetryNotice(
                error: preferences.storageError,
                onRetry: preferences.retryStorage),
            StorageRetryNotice(
                error: features.storageError, onRetry: features.retryStorage),
            StorageRetryNotice(
                error: calendars.storageError, onRetry: calendars.retryStorage),
            SettingsProfileCard(
              profile: profile,
              onAvatarTap: () => showSettingsAvatarPicker(context),
              onEditTap: () => showSettingsPersonalData(context),
            ),
            const SizedBox(height: 30),
            const SettingsSectionLabel(
              title: 'Health setup',
              subtitle: 'Control what the app tracks and displays.',
            ),
            const SizedBox(height: 12),
            SettingsGroup(
              children: [
                SettingsControlRow(
                  icon: Icons.person_outline_rounded,
                  tint: AppColors.cyan,
                  title: 'Personal data',
                  subtitle: _personalDataSummary(profile),
                  onTap: () => showSettingsPersonalData(context),
                ),
                const SettingsGroupDivider(),
                SettingsControlRow(
                  icon: Icons.dashboard_customize_outlined,
                  tint: AppColors.red,
                  title: 'Health modules',
                  subtitle: '$enabledModules of 4 optional modules enabled',
                  onTap: () => showSettingsHealthModules(context),
                ),
                const SettingsGroupDivider(),
                SettingsControlRow(
                  icon: Icons.calendar_month_outlined,
                  tint: AppColors.blue,
                  title: 'Calendar modules',
                  subtitle:
                      '${calendars.visibleCalendars.length} calendars visible',
                  onTap: () => showSettingsCalendarModules(context),
                ),
                const SettingsGroupDivider(),
                SettingsControlRow(
                  icon: Icons.flag_outlined,
                  tint: AppColors.green,
                  title: 'Health goals',
                  subtitle: profile.healthGoals.isEmpty
                      ? 'Choose what you want to improve'
                      : profile.healthGoals.take(2).join(' • '),
                  onTap: () => showSettingsHealthGoals(context),
                ),
                const SettingsGroupDivider(),
                SettingsControlRow(
                  icon: Icons.track_changes_rounded,
                  tint: AppColors.green,
                  title: 'Daily targets',
                  subtitle:
                      '${health.data.stepsGoal} steps • ${health.data.caloriesGoal} kcal • ${health.data.waterGoal} L',
                  onTap: () => showHealthTargetsSheet(context),
                ),
                const SettingsGroupDivider(),
                SettingsControlRow(
                  icon: Icons.health_and_safety_outlined,
                  tint: AppColors.red,
                  title: 'Data sources',
                  subtitle: _dataSourcesSummary(health),
                  onTap: () => showSettingsDataSources(context),
                ),
              ],
            ),
            const SizedBox(height: 30),
            const SettingsSectionLabel(
              title: 'App preferences',
              subtitle: 'Choose how your app looks and communicates.',
            ),
            const SizedBox(height: 12),
            SettingsGroup(
              children: [
                SettingsControlRow(
                  icon: Icons.notifications_none_rounded,
                  tint: AppColors.red,
                  title: 'Notifications',
                  subtitle: preferences.notificationsEnabled
                      ? 'Reminders and health alerts are on'
                      : 'All notifications are off',
                  trailing: Switch.adaptive(
                    value: preferences.notificationsEnabled,
                    activeTrackColor: AppColors.green,
                    onChanged: (value) => runStorageAction(context,
                        () => preferences.setNotificationsEnabled(value)),
                  ),
                ),
                const SettingsGroupDivider(),
                SettingsControlRow(
                  icon: Icons.language_rounded,
                  tint: AppColors.blue,
                  title: 'Language',
                  subtitle: preferences.language,
                  onTap: () => showSettingsLanguagePicker(context),
                ),
                const SettingsGroupDivider(),
                SettingsControlRow(
                  icon: Icons.contrast_rounded,
                  tint: AppColors.yellow,
                  title: 'Theme',
                  subtitle: _themeLabel(preferences.themeMode),
                  onTap: () => showSettingsThemePicker(context),
                ),
              ],
            ),
            const SizedBox(height: 30),
            const SettingsSectionLabel(
              title: 'Privacy & account',
              subtitle: 'Manage health-data access and your session.',
            ),
            const SizedBox(height: 12),
            SettingsGroup(
              children: [
                SettingsControlRow(
                  icon: Icons.restore_rounded,
                  tint: AppColors.blue,
                  title: 'Import previous device data',
                  subtitle:
                      'Recover calendar and focus data from older versions',
                  onTap: () => importPreviousAccountData(context),
                ),
                const SettingsGroupDivider(),
                SettingsControlRow(
                  icon: Icons.shield_outlined,
                  tint: AppColors.green,
                  title: 'Privacy',
                  subtitle: 'Permissions, sharing and app lock',
                  onTap: () => showSettingsPrivacy(context),
                ),
                const SettingsGroupDivider(),
                SettingsControlRow(
                  icon: Icons.logout_rounded,
                  tint: AppColors.blue,
                  title: 'Sign out',
                  subtitle: auth.email ?? 'End this local session',
                  onTap: () => signOutFromSettings(context),
                ),
                const SettingsGroupDivider(),
                SettingsControlRow(
                  icon: Icons.delete_outline_rounded,
                  tint: AppColors.red,
                  title: 'Clear this account’s local data',
                  subtitle: 'Other accounts are kept',
                  onTap: () => confirmLocalAccountDeletion(context),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Center(
              child: Text(
                'Health Tracker • Version 1.0.0',
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _personalDataSummary(ProfileProvider profile) {
    final values = <String>[
      if (profile.age != null) '${profile.age} years',
      if (profile.heightCm != null) '${profile.heightCm} cm',
      if (profile.weightKg != null) '${profile.weightKg} kg',
    ];
    return values.isEmpty ? 'Add your health information' : values.join(' • ');
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'Use device setting';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }

  String _dataSourcesSummary(HealthProvider health) {
    if (kIsWeb) return 'Import steps, pulse and sleep from Apple Health';

    if (health.appleHealthConnected) {
      return 'Apple Health connected';
    }
    return 'Connect Apple Health to sync your metrics';
  }
}
