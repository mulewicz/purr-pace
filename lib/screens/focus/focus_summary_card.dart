part of 'focus_screens.dart';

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
          StorageRetryNotice(
              error: focus.storageError, onRetry: focus.retryStorage),
          const SessionSummaryHeading(
            title: 'Focus',
            subtitle: 'A little space for what matters now.',
          ),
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
    final content = Column(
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
                  value: '${focus.weeklySummarySessions}', label: 'sessions')),
        ]),
        const SizedBox(height: 22),
        PrimaryButton(label: 'START FOCUS', onPressed: onStart),
      ],
    );
    return compact
        ? SessionSummaryBox(child: content)
        : SoftCard(
            padding: const EdgeInsets.all(24),
            borderRadius: 30,
            color: context.isDarkMode ? const Color(0xFF202027) : Colors.white,
            child: content,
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

String _focusDuration(int minutes) => minutes >= 60
    ? '${minutes ~/ 60}h ${minutes.remainder(60).toString().padLeft(2, '0')}m'
    : '$minutes min';
