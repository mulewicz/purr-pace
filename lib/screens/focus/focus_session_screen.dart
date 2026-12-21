part of 'focus_screens.dart';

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
        'assets/focus_cat_$pose.png',
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      );
}
