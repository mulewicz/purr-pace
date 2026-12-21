import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';

class HeartOverviewScreen extends StatelessWidget {
  const HeartOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    final dates = health.stepHistoryDates;
    final theme = Theme.of(context);
    final accent = context.isDarkMode ? AppColors.pink : AppColors.deepRed;
    final tint =
        context.isDarkMode ? const Color(0xFF422631) : AppColors.pinkBackground;
    final measuredAt = health.lastHeartRateMeasuredAt?.toLocal();
    final resting = health.restingHeartRate;
    final low = health.todayHeartRateMin;
    final high = health.todayHeartRateMax;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
      children: [
        Text('Pulse overview', style: theme.textTheme.titleLarge),
        const SizedBox(height: 16),
        SoftCard(
          color: tint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.favorite_rounded, color: accent, size: 19),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Latest pulse')),
                  if (health.supportsAppleHealth && health.appleHealthConnected)
                    IconButton(
                      tooltip: 'Refresh Apple Health',
                      color: accent,
                      onPressed:
                          health.isSyncing ? null : health.refreshAppleHealth,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  text: health.currentHeartRate?.toString() ?? '—',
                  children: const [
                    TextSpan(text: ' bpm', style: TextStyle(fontSize: 17)),
                  ],
                ),
                style: TextStyle(
                    color: accent, fontSize: 52, fontWeight: FontWeight.w700),
              ),
              Text(measuredAt == null
                  ? 'No recent measurement'
                  : '${MaterialLocalizations.of(context).formatShortDate(measuredAt)} · ${TimeOfDay.fromDateTime(measuredAt).format(context)}'),
              if (health.shouldOfferAppleHealthConnection)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: accent),
                  onPressed:
                      health.isSyncing ? null : health.connectAppleHealth,
                  child: Text(health.isSyncing
                      ? 'Connecting…'
                      : 'Connect Apple Health'),
                ),
              if (health.syncError case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Today', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              _PulseStat(
                label: 'Resting heart rate',
                value: resting == null ? '—' : '$resting bpm',
              ),
              const SizedBox(height: 4),
              Text('Typical adult resting range · 60–100 bpm',
                  style: TextStyle(color: accent, fontSize: 12)),
              const Divider(height: 24),
              _PulseStat(
                label: 'Lowest to highest',
                value: low == null || high == null ? '—' : '$low–$high bpm',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('7-day trend', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              const Text('Daily average · bpm'),
              const SizedBox(height: 14),
              _PulseTrend(
                averages: health.weeklyHeartRate,
                dates: dates,
                accent: accent,
                tint: tint,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: accent),
              onPressed: () => _showPulseGuide(context),
              icon: const Icon(Icons.info_outline_rounded),
              label: const Text('Learn more'),
            ),
            Flexible(
                child: Image.asset(
              'assets/cat_pulse.png',
              width: 96,
              height: 100,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            )),
          ],
        ),
      ],
    );
  }
}

class _PulseStat extends StatelessWidget {
  const _PulseStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      );
}

class _PulseTrend extends StatelessWidget {
  const _PulseTrend({
    required this.averages,
    required this.dates,
    required this.accent,
    required this.tint,
  });

  final List<int?> averages;
  final List<DateTime> dates;
  final Color accent;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    if (averages.every((value) => value == null)) {
      return const Text('No pulse measurements in the last 7 days.');
    }
    final peak = averages.whereType<int>().fold(1, (a, b) => a > b ? a : b);
    final localizations = MaterialLocalizations.of(context);
    return Row(
      children: [
        for (var i = 0; i < averages.length; i++)
          Expanded(
            child: Column(
              children: [
                Text(averages[i]?.toString() ?? '—',
                    style: TextStyle(color: accent, fontSize: 12)),
                const SizedBox(height: 5),
                Container(
                  width: 14,
                  height: 44,
                  alignment: Alignment.bottomCenter,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Container(
                    height: 44 * (averages[i] ?? 0).clamp(0, peak) / peak,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(localizations.narrowWeekdays[dates[i].weekday % 7],
                    style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
      ],
    );
  }
}

Future<void> _showPulseGuide(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('How to read your pulse',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              const Text(
                  'Resting pulse. For many adults, 60–100 bpm is typical when calm and resting. Check it under similar conditions each time, such as in the morning.'),
              const SizedBox(height: 12),
              const Text(
                  'After activity. Your pulse rises with exertion. Give yourself time to rest before comparing a reading with your resting pulse.'),
              const SizedBox(height: 12),
              const Text(
                  'Over time. The 7-day trend averages all recorded readings for each day, including readings taken during activity.'),
              const SizedBox(height: 16),
              const Text('Source · American Heart Association'),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
