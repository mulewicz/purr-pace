import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/calendar/calendar_data_provider.dart';
import '../../providers/settings/calendar_settings_provider.dart';
import '../../app/theme.dart';
import 'calendar_empty_day.dart';
import 'calendar_entry_details.dart';
import 'calendar_period_day.dart';
import 'calendar_presentation.dart';
import 'calendar_sport_day.dart';
import 'calendar_weather_cards.dart';
import 'work_event_form.dart';

class CalendarSelectedDateHeader extends StatelessWidget {
  const CalendarSelectedDateHeader(
      {super.key, required this.date, required this.kind});
  final DateTime date;
  final CalendarKind kind;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
              width: 4,
              height: 30,
              decoration: BoxDecoration(
                  color: calendarModeAccent(kind),
                  borderRadius: BorderRadius.circular(99))),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(calendarWeekdayDate(date),
                  style: Theme.of(context).textTheme.titleMedium),
              Text(calendarModeDayDescription(kind),
                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            ],
          ),
        ],
      );
}

class CalendarDayContent extends StatelessWidget {
  const CalendarDayContent({super.key, required this.kind, required this.date});
  final CalendarKind kind;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<CalendarDataProvider>();
    switch (kind) {
      case CalendarKind.work:
        final events = data.workEventsFor(date);
        return Column(
          children: [
            for (final event in events)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _WorkEventCard(event: event),
              ),
            if (events.isEmpty)
              CalendarEmptyDay(
                icon: Icons.event_available_outlined,
                title: 'Nothing scheduled yet',
                subtitle: 'Add a lecture, deadline, meeting, or study block.',
                button: 'Add event',
                onTap: () => showCalendarWorkEventForm(context, date),
              ),
          ],
        );
      case CalendarKind.period:
        return CalendarPeriodDayCard(
            date: date,
            log: data.periodLogFor(date),
            predicted: data.isForecastPeriodDay(date));
      case CalendarKind.sport:
        return CalendarSportDayContent(
            date: date, workouts: data.workoutsFor(date));
      case CalendarKind.weather:
        return CalendarWeatherDayContent(
          weather: data.weatherFor(date),
          isLoading: data.isWeatherLoading,
          error: data.weatherError,
          onRefresh: data.refreshWeather,
        );
    }
  }
}

class _WorkEventCard extends StatelessWidget {
  const _WorkEventCard({required this.event});
  final WorkCalendarEvent event;

  @override
  Widget build(BuildContext context) {
    final tint = calendarWorkCategoryColor(event.category);
    return InkWell(
      onTap: () => showCalendarWorkEventDetail(context, event),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            color: context.appCard, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                  color: tint.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(14)),
              child:
                  Icon(calendarWorkCategoryIcon(event.category), color: tint),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.title,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                      '${calendarTimeLabel(event.startTime)} – ${calendarTimeLabel(event.endTime)} • ${event.category}',
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 11)),
                  if (event.location.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(event.location,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 11)),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.appMutedText),
          ],
        ),
      ),
    );
  }
}

IconData calendarWorkCategoryIcon(String category) {
  switch (category) {
    case 'Lecture':
      return Icons.school_outlined;
    case 'Deadline':
      return Icons.assignment_late_outlined;
    case 'Study':
      return Icons.menu_book_outlined;
    case 'Personal':
      return Icons.person_outline_rounded;
    default:
      return Icons.groups_rounded;
  }
}

Color calendarWorkCategoryColor(String category) {
  switch (category) {
    case 'Deadline':
      return AppColors.red;
    case 'Study':
      return AppColors.blue;
    case 'Lecture':
      return AppColors.yellow;
    case 'Personal':
      return AppColors.cyan;
    default:
      return AppColors.green;
  }
}

String calendarModeDayDescription(CalendarKind kind) {
  switch (kind) {
    case CalendarKind.work:
      return 'Events, reminders and study blocks';
    case CalendarKind.period:
      return 'Symptoms, mood, flow and energy';
    case CalendarKind.sport:
      return 'Training history and daily goals';
    case CalendarKind.weather:
      return 'Conditions for outdoor activity';
  }
}
