import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/calendar/calendar_data_provider.dart';
import '../../providers/health/health_provider.dart';
import '../workout/workout_tracking_details.dart';
import '../../app/theme.dart';
import '../common.dart';
import '../shared/storage_retry_notice.dart';
import 'calendar_presentation.dart';
import 'calendar_sheet.dart';
import 'work_event_form.dart';

void showCalendarWorkEventDetail(
    BuildContext context, WorkCalendarEvent event) {
  final saveAction = FormStorageAction();
  showCalendarSheet(
    context,
    title: event.title,
    subtitle: '${calendarWeekdayDate(event.date)} • ${event.category}',
    builder: (detailContext) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DetailLine(Icons.schedule_outlined,
            '${calendarTimeLabel(event.startTime)} – ${calendarTimeLabel(event.endTime)}'),
        _DetailLine(Icons.notifications_none_rounded,
            '${event.reminderMinutes} min reminder'),
        if (event.location.isNotEmpty)
          _DetailLine(Icons.location_on_outlined, event.location),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
                child: SecondaryButton(
                    label: 'Edit',
                    onPressed: () {
                      closeCalendarSheet(detailContext);
                      showCalendarWorkEventForm(context, event.date,
                          existing: event);
                    })),
            const SizedBox(width: 10),
            IconButton(
              tooltip: 'Delete event',
              onPressed: () async {
                final saved = await saveAction.run(
                    detailContext,
                    () => detailContext
                        .read<CalendarDataProvider>()
                        .deleteWorkEvent(event.id));
                if (!saved) return;
                if (detailContext.mounted) {
                  closeCalendarSheet(detailContext);
                }
              },
              style: IconButton.styleFrom(foregroundColor: AppColors.deepRed),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
      ],
    ),
  );
}

void showCalendarWorkoutSummary(
    BuildContext context, WorkoutCalendarEvent workout) {
  final saveAction = FormStorageAction();
  showCalendarSheet(
    context,
    title: '${workout.type} summary',
    subtitle: calendarWeekdayDate(workout.date),
    builder: (context) => Column(
      children: [
        if (workout.tracking != null)
          WorkoutTrackingDetails(
            workout: workout,
            health: context.watch<HealthProvider>(),
          )
        else ...[
          Row(children: [
            _SummaryMetric(
                value: '${workout.durationMinutes}', label: 'minutes'),
            _SummaryMetric(
                value: workout.distanceKm.toStringAsFixed(1), label: 'km'),
            _SummaryMetric(value: '${workout.calories}', label: 'kcal'),
          ]),
          const SizedBox(height: 16),
          _DetailLine(Icons.speed_rounded, '${workout.intensity} intensity'),
        ],
        if (workout.notes.isNotEmpty)
          _DetailLine(Icons.notes_rounded, workout.notes),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: () async {
            final saved = await saveAction.run(
                context,
                () => context
                    .read<CalendarDataProvider>()
                    .deleteWorkout(workout.id));
            if (!saved) return;
            if (context.mounted) closeCalendarSheet(context);
          },
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Delete workout'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.deepRed),
        ),
      ],
    ),
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Icon(icon, color: AppColors.muted, size: 19),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13)))
        ]),
      );
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
              color: AppColors.green.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(15)),
          child: Column(children: [
            Text(value,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 10))
          ]),
        ),
      );
}
