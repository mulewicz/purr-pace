import 'package:material_ui/material_ui.dart';

import '../../models/calendar/period_history.dart';
import '../../providers/calendar/calendar_data_provider.dart';
import '../../app/theme.dart';
import '../common.dart';
import '../shared/storage_retry_notice.dart';
import 'period_log_form.dart';

class PeriodTodayCard extends StatelessWidget {
  const PeriodTodayCard({super.key, required this.data});

  final CalendarDataProvider data;

  Future<void> _recordStart(BuildContext context, DateTime today) async {
    final date = await showDatePicker(
      context: context,
      helpText: 'When did your period start?',
      confirmText: 'Save start',
      initialDate: today,
      firstDate: DateTime(today.year - 10),
      lastDate: today,
    );
    if (date != null && context.mounted) {
      await runStorageAction(context, () => data.recordPeriodStart(date));
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = calendarDateOnly(DateTime.now());
    final history = data.periodHistory;
    final start = history.lastStart(today);
    final forecast = history.forecast(today);
    final labels = MaterialLocalizations.of(context);

    final prediction = switch (forecast) {
      null => start == null
          ? 'Record a period start to begin tracking.'
          : 'Record another period start for an estimated range.',
      final range when range.latest.isBefore(today) =>
        'Last estimate passed. Log your next start when it happens.',
      final range when !today.isBefore(range.earliest) =>
        'Estimated start by ${labels.formatShortDate(range.latest)}.',
      final range =>
        'Estimated start · ${labels.formatShortDate(range.earliest)} – ${labels.formatShortDate(range.latest)}',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Today',
                        style: TextStyle(color: context.appMutedText)),
                    const SizedBox(height: 4),
                    Text(
                      start == null
                          ? 'Period tracker'
                          : 'Cycle day ${calendarDaysBetween(start, today) + 1}',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: context.appText),
                    ),
                    const SizedBox(height: 6),
                    Text(prediction,
                        style: TextStyle(color: context.appMutedText)),
                  ],
                ),
              ),
              Image.asset(
                'assets/cat_period.png',
                width: 90,
                height: 96,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF704369),
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _recordStart(context, today),
                child: const Text('Period started'),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.isDarkMode
                      ? context.appText
                      : const Color(0xFF704369),
                ),
                onPressed: () => showCalendarPeriodLogForm(context, today),
                child: Text(data.periodLogFor(today) == null
                    ? 'Log symptoms'
                    : 'Edit today'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class PeriodCalendarLegend extends StatelessWidget {
  const PeriodCalendarLegend({super.key});

  @override
  Widget build(BuildContext context) => const Wrap(
        spacing: 12,
        runSpacing: 6,
        children: [
          _LegendItem('Logged bleeding', Icons.circle, Color(0xFFF3A7BC), 12),
          _LegendItem(
              'Estimated days', Icons.circle_outlined, Color(0xFFC7688A), 12),
          _LegendItem('Symptoms', Icons.circle, Color(0xFF704369), 6),
        ],
      );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(this.label, this.icon, this.color, this.size);
  final String label;
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 14, child: Icon(icon, size: size, color: color)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      );
}

class PeriodPatternsCard extends StatelessWidget {
  const PeriodPatternsCard({super.key, required this.history});
  final PeriodHistory history;

  @override
  Widget build(BuildContext context) {
    final today = calendarDateOnly(DateTime.now());
    final lengths = history.recentLengths(today);
    final patterns = history.patterns(today);
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Patterns', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (lengths.isNotEmpty)
            Text(
                'Recent cycles · ${lengths.reversed.map((length) => '$length days').join(' · ')}'),
          if (lengths.isEmpty)
            const Text('Record two period starts to see your cycle length.'),
          const SizedBox(height: 8),
          if (patterns.isEmpty)
            const Text(
                'Log symptoms in the days before a period to see recurring entries.')
          else ...[
            const Text('Symptoms logged in the 5 days before a period'),
            for (final pattern in patterns)
              Material(
                  type: MaterialType.transparency,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(pattern.symptom),
                    trailing: Text(
                        '${pattern.cycles}/${pattern.loggedCycles} logged cycles'),
                  )),
          ],
        ],
      ),
    );
  }
}
