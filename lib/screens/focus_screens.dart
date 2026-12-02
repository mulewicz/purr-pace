import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../providers/focus_provider.dart';
import '../providers/app_settings_provider.dart';
import '../services/focus_alerts.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/storage_retry_notice.dart';

class FocusSummaryCarouselCard extends StatelessWidget {
  const FocusSummaryCarouselCard({super.key});

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusProvider>();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DetailTopBar(),
          StorageRetryNotice(
              error: focus.storageError, onRetry: focus.retryStorage),
          const SizedBox(height: 22),
          Text('Focus', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          const Text('A little space for what matters now.',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 18),
          FocusSummaryCard(
            focus: focus,
            compact: true,
            onStart: () => Navigator.pushNamed(context, AppRoutes.focusSession),
          ),
          const SizedBox(height: 28),
          _StudyBadgeTrail(focus: focus),
        ],
      ),
    );
  }
}

class FocusMinimalScreen extends StatelessWidget {
  const FocusMinimalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusProvider>();
    return AppPage(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DetailTopBar(onBack: () => Navigator.maybePop(context)),
            StorageRetryNotice(
                error: focus.storageError, onRetry: focus.retryStorage),
            const SizedBox(height: 22),
            Text('Focus', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            const Text('Give one thing your full attention.',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 22),
            FocusSummaryCard(
              focus: focus,
              onStart: () =>
                  Navigator.pushNamed(context, AppRoutes.focusSession),
            ),
            const SizedBox(height: 28),
            _StudyBadgeTrail(focus: focus),
          ],
        ),
      ),
    );
  }
}

class _StudyBadgeTrail extends StatelessWidget {
  const _StudyBadgeTrail({required this.focus});

  final FocusProvider focus;

  @override
  Widget build(BuildContext context) {
    final studyMinutes = focus.focusSessions
        .where((session) => session.completed && session.focusAreaId == 'study')
        .fold(0, (total, session) => total + session.durationMinutes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Study badges', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          '$studyMinutes min studied in total',
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 22),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Column(
              children: [
                for (var stage = 1; stage <= 10; stage++)
                  Builder(builder: (context) {
                    final target = stage * 30;
                    final stageStart = 15 * stage * (stage - 1);
                    final minutes =
                        (studyMinutes - stageStart).clamp(0, target).toInt();
                    return Align(
                      alignment: Alignment(
                        math.sin((stage - 1) * math.pi / 2) * .8,
                        0,
                      ),
                      child: _StudyBadgeRing(
                        stage: stage,
                        minutes: minutes,
                        target: target,
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StudyBadgeRing extends StatelessWidget {
  const _StudyBadgeRing({
    required this.stage,
    required this.minutes,
    required this.target,
  });

  final int stage;
  final int minutes;
  final int target;

  @override
  Widget build(BuildContext context) {
    final unlocked = minutes == target;
    final ringColor = context.appText;
    return Semantics(
      label: 'Study badge $stage',
      value: unlocked ? 'Unlocked' : '$minutes of $target minutes',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 88,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: minutes / target),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 450),
                builder: (context, progress, _) {
                  if (progress >= 1) {
                    return ClipOval(
                      child: Image.asset(
                        'assets/placeholders/focus_badge_$stage.png',
                        fit: BoxFit.cover,
                      ),
                    );
                  }
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        color: ringColor,
                        backgroundColor: ringColor.withValues(alpha: .18),
                      ),
                      Center(
                        child:
                            Icon(Icons.lock_outline_rounded, color: ringColor),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Text(
              unlocked ? '$target min' : '$minutes / $target min',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class FocusSummaryCard extends StatelessWidget {
  const FocusSummaryCard({
    required this.focus,
    required this.onStart,
    this.compact = false,
    super.key,
  });

  final FocusProvider focus;
  final VoidCallback onStart;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const dailyGoal = 120;
    final progress = (focus.todayFocusMinutes / dailyGoal).clamp(0.0, 1.0);
    return SoftCard(
      padding: EdgeInsets.all(compact ? 20 : 24),
      borderRadius: 30,
      color: context.isDarkMode ? const Color(0xFF202027) : Colors.white,
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.center_focus_strong_rounded,
                  size: 20, color: AppColors.ink),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                tooltip: 'Choose focus area',
                onSelected: focus.selectFocusArea,
                itemBuilder: (context) => focus.focusAreas
                    .map((area) => PopupMenuItem(
                          value: area.id,
                          child: Text('${area.icon}  ${area.label}'),
                        ))
                    .toList(),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(
                      '${focus.selectedFocusArea.icon}  ${focus.selectedFocusArea.label}',
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .7)),
                  const SizedBox(width: 3),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 16),
                ]),
              ),
              const Spacer(),
              Text('${focus.currentStreak} day streak',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            ],
          ),
          SizedBox(height: compact ? 22 : 30),
          SizedBox(
            height: compact ? 126 : 156,
            width: compact ? 126 : 156,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 8,
                  strokeCap: StrokeCap.round,
                  color: AppColors.ink,
                  backgroundColor: context.appLine,
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${focus.todayFocusMinutes}',
                          style: TextStyle(
                              fontSize: compact ? 31 : 38,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.5)),
                      const Text('MINUTES',
                          style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: .8)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
              '${dailyGoal - focus.todayFocusMinutes > 0 ? dailyGoal - focus.todayFocusMinutes : 0} min left to your daily goal',
              style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          const SizedBox(height: 20),
          Container(height: 1, color: context.appLine),
          const SizedBox(height: 13),
          Row(children: [
            const Text('THIS WEEK',
                style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .8)),
            const Spacer(),
            PopupMenuButton<String>(
              tooltip: 'Filter weekly summary',
              onSelected: focus.selectWeeklySummaryArea,
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'all', child: Text('All focus')),
                ...focus.focusAreas.map((area) => PopupMenuItem(
                      value: area.id,
                      child: Text('${area.icon}  ${area.label}'),
                    )),
              ],
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(focus.weeklySummaryLabel,
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700)),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 16),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: _FocusSummaryMetric(
                    value: _focusDuration(focus.weeklySummaryMinutes),
                    label: 'this week')),
            Container(height: 30, width: 1, color: context.appLine),
            Expanded(
                child: _FocusSummaryMetric(
                    value: '${focus.weeklySummarySessions}',
                    label: 'sessions')),
          ]),
          const SizedBox(height: 22),
          PrimaryButton(label: 'START FOCUS', onPressed: onStart),
        ],
      ),
    );
  }
}

class _FocusSummaryMetric extends StatelessWidget {
  const _FocusSummaryMetric({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(label,
            style: const TextStyle(color: AppColors.muted, fontSize: 10)),
      ]);
}

class FocusFloraJourneyScreen extends StatelessWidget {
  const FocusFloraJourneyScreen({super.key});

  @override
  Widget build(BuildContext context) => const FocusMinimalScreen();
}

class FocusSessionScreen extends StatefulWidget {
  const FocusSessionScreen({super.key});

  @override
  State<FocusSessionScreen> createState() => _FocusSessionScreenState();
}

class _FocusSessionScreenState extends State<FocusSessionScreen>
    with WidgetsBindingObserver {
  Duration? _endedEarlyAfter;
  late FocusProvider _focus;
  bool _alertEnabled = false;
  Future<void>? _pendingAlert;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _focus = context.read<FocusProvider>();
  }

  void _start() {
    _alertEnabled =
        context.read<AppSettingsProvider?>()?.notificationsEnabled ?? true;
    if (_alertEnabled) unawaited(prepareFocusAlert());
    _focus.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (_focus.leaveFocus() && _alertEnabled) {
        _pendingAlert = showFocusAlert();
      }
    } else if (state == AppLifecycleState.resumed) {
      final interrupted = _focus.returnToFocus();
      if (interrupted != null && mounted) {
        setState(() => _endedEarlyAfter = interrupted);
      }
      final alert = _pendingAlert;
      _pendingAlert = null;
      if (alert != null) unawaited(alert.then((_) => dismissFocusAlert()));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusProvider>();
    final endedEarlyAfter = _endedEarlyAfter;
    if (endedEarlyAfter != null) {
      return AppPage(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                const Flexible(
                  flex: 4,
                  child: _FocusCatArtwork('ufo'),
                ),
                Text(
                  'The aliens took your cat!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  endedEarlyAfter.inMinutes > 0
                      ? '${endedEarlyAfter.inMinutes} min focused'
                      : '${endedEarlyAfter.inSeconds} sec focused',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text('Only completed sessions count towards badges.',
                    textAlign: TextAlign.center),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: const Text('Done'),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _endedEarlyAfter = null);
                    _start();
                  },
                  child: const Text('Restart'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final minutes = focus.remaining.inMinutes.toString().padLeft(2, '0');
    final seconds =
        focus.remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    final progress =
        1 - focus.remaining.inSeconds / focus.plannedDuration.inSeconds;
    final paused = focus.hasActiveSession && !focus.isRunning;
    return PopScope(
      canPop: !focus.hasActiveSession,
      child: AppPage(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: focus.hasActiveSession
                          ? null
                          : () => Navigator.maybePop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                    const Expanded(
                      child: Text('Focus session',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('FOCUS ON',
                    style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .8)),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final area in focus.focusAreas) ...[
                        ChoiceChip(
                          label: Text('${area.icon} ${area.label}'),
                          selected: area.id == focus.selectedFocusArea.id,
                          onSelected: (_) => focus.selectFocusArea(area.id),
                          selectedColor: AppColors.ink,
                          labelStyle: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: area.id == focus.selectedFocusArea.id
                                ? Colors.white
                                : AppColors.ink,
                          ),
                          side: BorderSide(color: context.appLine),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const Spacer(),
                Flexible(
                  flex: 4,
                  child: _FocusCatArtwork(paused ? 'sitting' : 'walking'),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (focus.canAdjustDuration)
                      IconButton(
                        tooltip: 'Subtract 5 minutes',
                        onPressed: focus.plannedDuration.inMinutes >
                                FocusProvider.minSessionMinutes
                            ? () => focus.adjustDuration(increase: false)
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                    Flexible(
                      child: Text('$minutes:$seconds',
                          style: const TextStyle(
                            fontSize: 62,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -3,
                          )),
                    ),
                    if (focus.canAdjustDuration)
                      IconButton(
                        tooltip: 'Add 5 minutes',
                        onPressed: focus.plannedDuration.inMinutes <
                                FocusProvider.maxSessionMinutes
                            ? () => focus.adjustDuration(increase: true)
                            : null,
                        icon: const Icon(Icons.add_rounded),
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                    focus.isRunning
                        ? 'Stay with one thing at a time.'
                        : paused
                            ? 'Taking a break.'
                            : 'Ready when you are.',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 13)),
                const SizedBox(height: 18),
                Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: AppColors.green.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress.clamp(.015, 1),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.green,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text('${(progress * 100).round()}% of this focus session',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 11)),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: focus.isRunning ? focus.pause : _start,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(17)),
                        ),
                        child: Text(focus.isRunning
                            ? 'PAUSE'
                            : (paused ? 'RESUME' : 'START')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          final interrupted = focus.finish();
                          if (interrupted != null) {
                            setState(() => _endedEarlyAfter = interrupted);
                          } else {
                            Navigator.maybePop(context);
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.ink,
                          minimumSize: const Size.fromHeight(54),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(17)),
                        ),
                        child: const Text('FINISH'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusCatArtwork extends StatelessWidget {
  const _FocusCatArtwork(this.pose);

  final String pose;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/placeholders/focus_cat_$pose.png',
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      );
}

String _focusDuration(int minutes) => minutes >= 60
    ? '${minutes ~/ 60}h ${minutes.remainder(60).toString().padLeft(2, '0')}m'
    : '$minutes min';
