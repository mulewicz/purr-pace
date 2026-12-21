import 'package:material_ui/material_ui.dart';

import '../../providers/settings/calendar_settings_provider.dart';
import '../../app/theme.dart';

export '../../models/calendar/calendar_models.dart'
    show calendarDateOnly, sameCalendarDay;

Color calendarModeBackground(CalendarKind kind) {
  switch (kind) {
    case CalendarKind.work:
      return AppColors.ink;
    case CalendarKind.period:
      return AppColors.pinkBackground;
    case CalendarKind.sport:
      return const Color(0xFFE4F4E7);
    case CalendarKind.weather:
      return AppColors.blueBackground;
  }
}

Color calendarModeAccent(CalendarKind kind) {
  switch (kind) {
    case CalendarKind.work:
      return AppColors.yellow;
    case CalendarKind.period:
      return AppColors.deepRed;
    case CalendarKind.sport:
      return AppColors.green;
    case CalendarKind.weather:
      return AppColors.blue;
  }
}

Color calendarModeText(CalendarKind kind) =>
    kind == CalendarKind.work ? Colors.white : AppColors.ink;
Color calendarSelectedText(CalendarKind kind) =>
    kind == CalendarKind.work ? AppColors.ink : Colors.white;
Color calendarModeMuted(CalendarKind kind) =>
    kind == CalendarKind.work ? Colors.white60 : AppColors.muted;

List<DateTime?> calendarMonthDays(DateTime month) {
  final first = DateTime(month.year, month.month, 1);
  final total = DateTime(month.year, month.month + 1, 0).day;
  final leading = first.weekday % 7;
  final length = ((leading + total + 6) ~/ 7) * 7;
  return List.generate(length, (index) {
    final day = index - leading + 1;
    return day < 1 || day > total
        ? null
        : DateTime(month.year, month.month, day);
  });
}

DateTime calendarMonthStart(DateTime value) =>
    DateTime(value.year, value.month);
String calendarTimeLabel(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
String calendarMonthLabel(DateTime date) => '${const [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ][date.month - 1]} ${date.year}';
String calendarWeekdayDate(DateTime date) => '${const [
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday'
    ][date.weekday % 7]}, ${calendarShortDate(date)}';
String calendarShortDate(DateTime date) => '${date.day} ${const [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ][date.month - 1]}';
