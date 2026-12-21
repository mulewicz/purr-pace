part of 'focus_screens.dart';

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
                        'assets/focus_badge_$stage.png',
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
