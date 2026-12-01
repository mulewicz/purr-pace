import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/calendar_settings_provider.dart';
import '../../providers/feature_settings_provider.dart';
import '../../theme.dart';
import '../storage_retry_notice.dart';
import 'settings_sheet.dart';

void showSettingsHealthModules(BuildContext context) {
  showSettingsSheet(
    context,
    title: 'Health modules',
    subtitle: 'Choose the insights available across your app.',
    builder: (_) => Consumer<FeatureSettingsProvider>(
      builder: (context, features, _) => Column(children: [
        StorageRetryNotice(
            error: features.storageError, onRetry: features.retryStorage),
        SettingsSheetGroup(
          children: [
            SettingsSheetSwitch(
              icon: Icons.calendar_month_outlined,
              tint: AppColors.pink,
              title: 'Cycle tracking',
              value: features.periodTrackerEnabled,
              onChanged: features.setPeriodTrackerEnabled,
            ),
            SettingsSheetSwitch(
              icon: Icons.bedtime_outlined,
              tint: AppColors.blue,
              title: 'Sleep',
              value: features.sleepEnabled,
              onChanged: features.setSleepEnabled,
            ),
            SettingsSheetSwitch(
              icon: Icons.fitness_center_outlined,
              tint: AppColors.green,
              title: 'Workout history',
              value: features.workoutHistoryEnabled,
              onChanged: features.setWorkoutHistoryEnabled,
            ),
            SettingsSheetSwitch(
              icon: Icons.auto_awesome_outlined,
              tint: AppColors.cyan,
              title: 'Health insights',
              value: features.insightsEnabled,
              onChanged: features.setInsightsEnabled,
            ),
          ],
        ),
      ]),
    ),
  );
}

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
