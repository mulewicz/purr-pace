import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/settings/app_settings_provider.dart';
import '../../app/theme.dart';
import '../shared/storage_retry_notice.dart';
import 'settings_sheet.dart';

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
    subtitle: 'Choose how Purr & Pace looks on this device.',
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
