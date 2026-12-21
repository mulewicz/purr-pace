import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/settings/calendar_settings_provider.dart';
import '../shared/storage_retry_notice.dart';
import 'settings_sheet.dart';

void showSettingsCalendarModules(BuildContext context) {
  showSettingsSheet(
    context,
    title: 'Calendar modules',
    subtitle: 'Choose which calendars appear in your planner.',
    builder: (_) => Consumer<CalendarSettingsProvider>(
      builder: (context, calendars, _) => Column(children: [
        StorageRetryNotice(
            error: calendars.storageError, onRetry: calendars.retryStorage),
        SettingsSheetGroup(
          children: [
            for (final kind in CalendarKind.values)
              SettingsSheetSwitch(
                icon: kind.icon,
                tint: kind.color,
                title: kind.title,
                value: calendars.isEnabled(kind),
                onChanged: (value) => calendars.setEnabled(kind, value),
              ),
          ],
        ),
      ]),
    ),
  );
}
