import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app/app_routes.dart';
import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/sleep/sleep_timeline.dart';
import '../../widgets/sleep/night_rate_card.dart';

class SleepDetailScreen extends StatelessWidget {
  const SleepDetailScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    final sleep = health.sleepSummary;
    final content = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!embedded) const DetailTopBar(),
          const SizedBox(height: 24),
          const Center(
            child: Text('Last night',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(_durationLabel(sleep.asleep),
                style:
                    const TextStyle(fontSize: 40, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              sleep.hasData
                  ? health.lastAppleHealthImport == null
                      ? 'Synced from Apple Health'
                      : 'Imported from Apple Health'
                  : 'No sleep data yet',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
          Center(
              child: Image.asset(
            'assets/cat_sleep.png',
            width: 152,
            height: 126,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          )),
          _SleepTimeCard(sleep: sleep),
          const SizedBox(height: 30),
          Row(
            children: [
              Text('Sleep stages',
                  style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              if (health.sleepStages.isNotEmpty)
                InkWell(
                  onTap: () => _showSleepStageDetails(
                    context,
                    segments: health.sleepStages,
                    bedtime: sleep.bedtime,
                    wakeTime: sleep.wakeTime,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  child: const _StageDetailsHint(),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(_sleepRangeLabel(sleep),
              style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 14),
          InkWell(
            onTap: health.sleepStages.isEmpty
                ? null
                : () => _showSleepStageDetails(
                      context,
                      segments: health.sleepStages,
                      bedtime: sleep.bedtime,
                      wakeTime: sleep.wakeTime,
                    ),
            borderRadius: BorderRadius.circular(22),
            child: AnimateOnVisible(
              builder: (context, visible) => SoftCard(
                padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
                child: SizedBox(
                  height: 194,
                  child: SleepTimeline(
                    play: visible,
                    segments: health.sleepStages,
                    bedtime: sleep.bedtime,
                    wakeTime: sleep.wakeTime,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: health.sleepStages.isEmpty
                ? null
                : () => _showSleepStageDetails(
                      context,
                      segments: health.sleepStages,
                      bedtime: sleep.bedtime,
                      wakeTime: sleep.wakeTime,
                    ),
            borderRadius: BorderRadius.circular(22),
            child: _SleepStageSummary(sleep: sleep),
          ),
          const SizedBox(height: 30),
          Text('Sleeping heart rate',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text('Your overnight average',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 14),
          _SleepingHeartRateCard(measurement: health.sleepingHeartRate),
          for (final breathing in [false, true]) ...[
            const SizedBox(height: 16),
            NightRateCard(
                breathing: breathing,
                emptyHint: breathing ? health.breathingHint : null,
                start: sleep.bedtime,
                end: sleep.wakeTime,
                samples: health.nightRates(breathing: breathing)),
          ],
          const SizedBox(height: 30),
          Text('Weekly consistency',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text('How consistent your sleep schedule was',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 14),
          _WeeklyConsistencyCard(nights: health.weeklySleep),
        ],
      ),
    );

    if (embedded) return content;
    return AppPage(
      bottomNavigationBar: HealthBottomNav(
        selectedIndex: 1,
        onHome: () => Navigator.pushNamedAndRemoveUntil(
            context, AppRoutes.home, (_) => false),
        onCenter: () => Navigator.pushNamed(context, AppRoutes.healthMetrics),
        onProfile: () => Navigator.pushNamed(context, AppRoutes.calendar),
      ),
      child: content,
    );
  }
}

class _StageDetailsHint extends StatelessWidget {
  const _StageDetailsHint();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.blue.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Details',
                style: TextStyle(
                    color: AppColors.blue,
                    fontSize: 10,
                    fontWeight: FontWeight.w600)),
            SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded, color: AppColors.blue, size: 16),
          ],
        ),
      );
}

void _showSleepStageDetails(
  BuildContext context, {
  required List<SleepStageSegment> segments,
  required DateTime? bedtime,
  required DateTime? wakeTime,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _SleepStageDetailsSheet(
      segments: segments,
      bedtime: bedtime,
      wakeTime: wakeTime,
    ),
  );
}

class _SleepStageDetailsSheet extends StatelessWidget {
  const _SleepStageDetailsSheet({
    required this.segments,
    required this.bedtime,
    required this.wakeTime,
  });

  final List<SleepStageSegment> segments;
  final DateTime? bedtime;
  final DateTime? wakeTime;

  @override
  Widget build(BuildContext context) {
    final ordered = [...segments]..sort((a, b) => a.start.compareTo(b.start));
    final dark = context.isDarkMode;
    return SafeArea(
      top: false,
      child: Container(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .88),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1B1B21) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.appLine,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text('Sleep stages',
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                bedtime == null || wakeTime == null
                    ? 'Detailed timing from Apple Health'
                    : '${sleepClockLabel(bedtime)} – ${sleepClockLabel(wakeTime)} · ${_durationLabel(wakeTime!.difference(bedtime!))}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 22),
              SoftCard(
                padding: const EdgeInsets.fromLTRB(14, 20, 14, 12),
                child: SizedBox(
                  height: 145,
                  child: SleepDetailTimeline(
                    segments: ordered,
                    bedtime: bedtime,
                    wakeTime: wakeTime,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text('Timeline', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              const Text('Every interval recorded for this sleep session.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 12),
              SoftCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var index = 0; index < ordered.length; index++) ...[
                      _SleepStageInterval(segment: ordered[index]),
                      if (index < ordered.length - 1) const Divider(height: 1),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SleepStageInterval extends StatelessWidget {
  const _SleepStageInterval({required this.segment});
  final SleepStageSegment segment;

  @override
  Widget build(BuildContext context) => ListTile(
        dense: true,
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: sleepStageColor(segment.stage).withValues(alpha: .14),
            shape: BoxShape.circle,
          ),
          child: Icon(_stageIcon(segment.stage),
              color: sleepStageColor(segment.stage), size: 18),
        ),
        title: Text(_stageLabel(segment.stage),
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
            '${sleepClockLabel(segment.start)} – ${sleepClockLabel(segment.end)}'),
        trailing: Text(_durationLabel(segment.end.difference(segment.start)),
            style: const TextStyle(fontWeight: FontWeight.w600)),
      );
}

String _stageLabel(SleepStageKind stage) => switch (stage) {
      SleepStageKind.awake => 'Awake',
      SleepStageKind.rem => 'REM',
      SleepStageKind.light => 'Light sleep',
      SleepStageKind.deep => 'Deep sleep',
    };

IconData _stageIcon(SleepStageKind stage) => switch (stage) {
      SleepStageKind.awake => Icons.visibility_outlined,
      SleepStageKind.rem => Icons.bedtime_outlined,
      SleepStageKind.light => Icons.nightlight_outlined,
      SleepStageKind.deep => Icons.dark_mode_outlined,
    };

class _SleepTimeCard extends StatelessWidget {
  const _SleepTimeCard({required this.sleep});

  final SleepSummary sleep;

  @override
  Widget build(BuildContext context) => SoftCard(
        child: Row(
          children: [
            Expanded(
              child: _SleepTimeItem(
                icon: Icons.nightlight_round,
                tint: AppColors.blue,
                label: 'Bedtime',
                value: sleepClockLabel(sleep.bedtime),
              ),
            ),
            const _SleepCardDivider(),
            Expanded(
              child: _SleepTimeItem(
                icon: Icons.wb_sunny_outlined,
                tint: AppColors.yellow,
                label: 'Wake time',
                value: sleepClockLabel(sleep.wakeTime),
              ),
            ),
          ],
        ),
      );
}

class _SleepTimeItem extends StatelessWidget {
  const _SleepTimeItem({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Icon(icon, color: tint, size: 22),
          const SizedBox(height: 8),
          Text(value,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(label,
              style: const TextStyle(color: AppColors.muted, fontSize: 10)),
        ],
      );
}

class _SleepCardDivider extends StatelessWidget {
  const _SleepCardDivider();

  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 48,
        color: context.appLine,
      );
}

class _SleepStageSummary extends StatelessWidget {
  const _SleepStageSummary({required this.sleep});

  final SleepSummary sleep;

  @override
  Widget build(BuildContext context) => SoftCard(
        child: Column(
          children: [
            _SleepStageRow(
                label: 'Deep sleep',
                value: _durationLabel(sleep.deep),
                color: AppColors.ink),
            const Divider(height: 20),
            _SleepStageRow(
                label: 'REM',
                value: _durationLabel(sleep.rem),
                color: AppColors.purple),
            const Divider(height: 20),
            _SleepStageRow(
                label: 'Light sleep',
                value: _durationLabel(sleep.light),
                color: AppColors.blue),
            const Divider(height: 20),
            _SleepStageRow(
                label: 'Awake',
                value: _durationLabel(sleep.awake),
                color: AppColors.red),
          ],
        ),
      );
}

String _durationLabel(Duration duration) {
  if (duration <= Duration.zero) return '—';
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  return hours == 0
      ? '$minutes min'
      : '$hours h ${minutes.toString().padLeft(2, '0')} min';
}

String _sleepRangeLabel(SleepSummary sleep) => sleep.bedtime == null ||
        sleep.wakeTime == null
    ? 'Sleep stages will appear after the first sync'
    : 'From ${sleepClockLabel(sleep.bedtime)} to ${sleepClockLabel(sleep.wakeTime)}';

class _SleepStageRow extends StatelessWidget {
  const _SleepStageRow(
      {required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 9),
          Text(label, style: const TextStyle(fontSize: 13)),
          const Spacer(),
          Text(value,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      );
}

class _SleepingHeartRateCard extends StatelessWidget {
  const _SleepingHeartRateCard({required this.measurement});
  final ({int? current, int? previousAverage}) measurement;

  @override
  Widget build(BuildContext context) {
    final current = measurement.current;
    final prior = measurement.previousAverage;
    return SoftCard(
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
                color: AppColors.pink.withValues(alpha: .14),
                shape: BoxShape.circle),
            child: const Icon(Icons.favorite_rounded,
                color: AppColors.deepRed, size: 24),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(current == null ? '—' : '$current bpm',
                    style: const TextStyle(
                        fontSize: 21, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                const Text('Sleeping HR',
                    style: TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ),
          ),
          if (current != null && prior != null)
            Flexible(
                child: Text(
              current == prior
                  ? 'Matches your recent average'
                  : '${(current - prior).abs()} bpm ${current > prior ? 'above' : 'below'} your recent average',
              textAlign: TextAlign.right,
              style: const TextStyle(color: AppColors.muted, fontSize: 10),
            )),
          if (current == null)
            const Flexible(
                child: Text(
              'No overnight pulse data',
              textAlign: TextAlign.right,
              style: TextStyle(color: AppColors.muted, fontSize: 10),
            )),
        ],
      ),
    );
  }
}

class _WeeklyConsistencyCard extends StatelessWidget {
  const _WeeklyConsistencyCard({required this.nights});

  final List<SleepNightSummary> nights;

  @override
  Widget build(BuildContext context) {
    if (nights.isEmpty) {
      return const SoftCard(
        child: Column(
          children: [
            Icon(Icons.nights_stay_outlined, color: AppColors.blue, size: 30),
            SizedBox(height: 10),
            Text('No weekly sleep history yet',
                style: TextStyle(fontWeight: FontWeight.w600)),
            SizedBox(height: 4),
            Text('Sync a few nights from Apple Health to see consistency.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 11)),
          ],
        ),
      );
    }
    final bedtimeMinutes = nights
        .map((night) => night.summary.bedtime!)
        .map((time) => time.hour * 60 + time.minute)
        .map((minutes) => minutes < 12 * 60 ? minutes + 24 * 60 : minutes)
        .toList();
    final average =
        bedtimeMinutes.reduce((a, b) => a + b) / bedtimeMinutes.length;
    final variation = bedtimeMinutes
            .map((minutes) => (minutes - average).abs())
            .reduce((a, b) => a + b) /
        bedtimeMinutes.length;
    final score = (100 - variation * 1.5).clamp(0, 100).round();
    final label = score >= 80
        ? 'Great'
        : score >= 60
            ? 'Good'
            : 'Variable';
    final tint = score >= 60 ? AppColors.green : AppColors.yellow;
    final days = <int>{for (final night in nights) night.day.weekday};
    return SoftCard(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.auto_graph_rounded, color: AppColors.blue),
              const SizedBox(width: 9),
              Text('$score%',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w600)),
              const SizedBox(width: 6),
              const Text('consistent',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
              const Spacer(),
              Text(label,
                  style: TextStyle(color: tint, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var day = 1; day <= 7; day++)
                _ConsistencyDay(
                  day: const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day - 1],
                  active: days.contains(day),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Based on ${nights.length} synced ${nights.length == 1 ? 'night' : 'nights'} · average bedtime deviation ${variation.round()} min.',
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ConsistencyDay extends StatelessWidget {
  const _ConsistencyDay({required this.day, required this.active});
  final String day;
  final bool active;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Container(
            width: 25,
            height: 34,
            decoration: BoxDecoration(
              color: active
                  ? AppColors.blue.withValues(alpha: .2)
                  : context.appLine,
              borderRadius: BorderRadius.circular(10),
            ),
            child: active
                ? const Icon(Icons.check_rounded,
                    color: AppColors.blue, size: 16)
                : null,
          ),
          const SizedBox(height: 5),
          Text(day,
              style: const TextStyle(color: AppColors.muted, fontSize: 10)),
        ],
      );
}
