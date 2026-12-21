import 'package:material_ui/material_ui.dart';

import '../../providers/calendar/calendar_data_provider.dart';
import '../../app/theme.dart';
import 'calendar_empty_day.dart';
import 'period_log_form.dart';

class CalendarPeriodDayCard extends StatelessWidget {
  const CalendarPeriodDayCard(
      {super.key,
      required this.date,
      required this.log,
      required this.predicted});
  final DateTime date;
  final PeriodLog? log;
  final bool predicted;

  @override
  Widget build(BuildContext context) {
    if (log == null) {
      return CalendarEmptyDay(
        icon: Icons.favorite_outline_rounded,
        title: predicted ? 'Predicted period day' : 'No cycle log for this day',
        subtitle: predicted
            ? 'Log your symptoms and how you feel to improve cycle insights.'
            : 'Track mood, cramps, flow, energy and symptoms.',
        button: 'Log symptoms',
        onTap: () => showCalendarPeriodLogForm(context, date),
      );
    }
    final currentLog = log!;
    return InkWell(
      onTap: () =>
          showCalendarPeriodLogForm(context, date, existing: currentLog),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
            color: AppColors.pinkBackground,
            borderRadius: BorderRadius.circular(22)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.favorite_rounded, color: AppColors.deepRed),
                const SizedBox(width: 8),
                Text(currentLog.startsPeriod ? 'Period started' : 'Cycle log',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                Text(currentLog.mood,
                    style: const TextStyle(
                        color: AppColors.deepRed, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 13),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                if (currentLog.flow != 'None')
                  _InfoChip('Flow: ${currentLog.flow}'),
                if (currentLog.cramps > 0)
                  _InfoChip('Cramps: ${currentLog.cramps}/5'),
                if (currentLog.energy > 0)
                  _InfoChip('Energy: ${currentLog.energy}/5'),
                ...currentLog.symptoms.map(_InfoChip.new),
              ],
            ),
            if (currentLog.notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(currentLog.notes,
                  style:
                      const TextStyle(color: AppColors.inkSoft, fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
            color: Colors.white54, borderRadius: BorderRadius.circular(99)),
        child: Text(text, style: const TextStyle(fontSize: 10)),
      );
}
