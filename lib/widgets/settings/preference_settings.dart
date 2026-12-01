import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_settings_provider.dart';
import '../../theme.dart';
import '../storage_retry_notice.dart';
import 'settings_sheet.dart';

Future<void> showSettingsLanguagePicker(BuildContext context) async {
  final saveAction = FormStorageAction();
  const languages = ['English', 'Polski', 'Deutsch', 'Español'];
  final preferences = context.read<AppSettingsProvider>();
  final loaded = await runStorageAction(context, () => preferences.ready);
  if (!loaded || !context.mounted) return;
  await showSettingsSheet(
    context,
    title: 'Language',
    subtitle: 'Choose the language used by the application.',
    builder: (sheetContext) => _PreferencesPanel(
        builder: (preferences) => RadioGroup<String>(
              groupValue: preferences.language,
              onChanged: (value) async {
                if (value == null) return;
                final saved = await saveAction.run(
                    sheetContext, () => preferences.setLanguage(value));
                if (saved && sheetContext.mounted) {
                  closeSettingsSheet(sheetContext);
                }
              },
              child: SettingsSheetGroup(
                children: [
                  for (final language in languages)
                    RadioListTile<String>(
                      value: language,
                      title: Text(language),
                      activeColor: AppColors.ink,
                    ),
                ],
              ),
            )),
  );
}

Future<void> showSettingsThemePicker(BuildContext context) async {
  final saveAction = FormStorageAction();
  final preferences = context.read<AppSettingsProvider>();
  final loaded = await runStorageAction(context, () => preferences.ready);
  if (!loaded || !context.mounted) return;
  const options = [
    (ThemeMode.light, 'Light', Icons.light_mode_outlined),
    (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
    (ThemeMode.system, 'Use device setting', Icons.settings_suggest_outlined),
  ];
  await showSettingsSheet(
    context,
    title: 'Theme',
    subtitle: 'Choose how Health Tracker looks on this device.',
    builder: (sheetContext) => _PreferencesPanel(
        builder: (preferences) => RadioGroup<ThemeMode>(
              groupValue: preferences.themeMode,
              onChanged: (value) async {
                if (value == null) return;
                final saved = await saveAction.run(
                    sheetContext, () => preferences.setThemeMode(value));
                if (saved && sheetContext.mounted) {
                  closeSettingsSheet(sheetContext);
                }
              },
              child: SettingsSheetGroup(
                children: [
                  for (final option in options)
                    RadioListTile<ThemeMode>(
                      value: option.$1,
                      title: Text(option.$2),
                      secondary: Icon(option.$3),
                      activeColor: AppColors.yellow,
                    ),
                ],
              ),
            )),
  );
}

void showSettingsPrivacy(BuildContext context) {
  showSettingsSheet(
    context,
    title: 'Privacy',
    subtitle: 'You are always in control of your health data.',
    builder: (_) => Consumer<AppSettingsProvider>(
      builder: (context, preferences, _) => Column(
        children: [
          StorageRetryNotice(
              error: preferences.storageError,
              onRetry: preferences.retryStorage),
          SettingsSheetGroup(
            children: [
              SettingsSheetSwitch(
                icon: Icons.share_outlined,
                tint: AppColors.blue,
                title: 'Health data sharing',
                value: preferences.dataSharingEnabled,
                onChanged: preferences.setDataSharingEnabled,
              ),
              SettingsSheetSwitch(
                icon: Icons.analytics_outlined,
                tint: AppColors.cyan,
                title: 'Anonymous analytics',
                value: preferences.analyticsEnabled,
                onChanged: preferences.setAnalyticsEnabled,
              ),
              SettingsSheetSwitch(
                icon: Icons.fingerprint_rounded,
                tint: AppColors.green,
                title: 'Biometric app lock',
                value: preferences.biometricLockEnabled,
                onChanged: preferences.setBiometricLockEnabled,
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Your health information stays on this device unless you enable sharing.',
            style: TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      ),
    ),
  );
}

class _PreferencesPanel extends StatelessWidget {
  const _PreferencesPanel({required this.builder});
  final Widget Function(AppSettingsProvider) builder;
  @override
  Widget build(BuildContext context) => Consumer<AppSettingsProvider>(
        builder: (context, preferences, _) => Column(children: [
          StorageRetryNotice(
              error: preferences.storageError,
              onRetry: preferences.retryStorage),
          builder(preferences),
        ]),
      );
}
