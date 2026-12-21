import 'package:material_ui/material_ui.dart';

import '../../providers/settings/calendar_settings_provider.dart';
import 'period_log_form.dart';
import 'work_event_form.dart';
import 'workout_form.dart';

void openCalendarModeAction(
    BuildContext context, CalendarKind kind, DateTime date) {
  switch (kind) {
    case CalendarKind.work:
      showCalendarWorkEventForm(context, date);
    case CalendarKind.period:
      showCalendarPeriodLogForm(context, date);
    case CalendarKind.sport:
      showCalendarWorkoutForm(context, date);
    case CalendarKind.weather:
      break;
  }
}
