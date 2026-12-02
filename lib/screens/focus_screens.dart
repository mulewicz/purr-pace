import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../models/focus_flora_models.dart';
import '../providers/focus_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/storage_retry_notice.dart';

class FocusFloraCarouselCard extends StatelessWidget {
  const FocusFloraCarouselCard({super.key, this.onOpen});

  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusProvider>();
    final plant = focus.currentPlant;
    final country = focus.currentCountry;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DetailTopBar(),
          StorageRetryNotice(
              error: focus.storageError, onRetry: focus.retryStorage),
          const SizedBox(height: 22),
          Text('Grow your focus',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          const Text('Focus minutes reveal plants from around the world.',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 18),
          SoftCard(
            color: AppColors.ink,
            onTap: onOpen ??
                () => Navigator.pushNamed(context, AppRoutes.focusFlora),
            child: Column(
              children: [
                _PlantArtwork(plant: plant, height: 190, dark: true),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(plant.name,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600)),
                          Text('${country.name} · ${country.continent}',
                              style: const TextStyle(
                                  color: Colors.white60, fontSize: 11)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_rounded,
                        color: AppColors.green),
                  ],
                ),
                const SizedBox(height: 15),
                _FloraProgress(value: plant.progress, dark: true),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                        '${plant.accumulatedFocusMinutes} / ${plant.requiredFocusMinutes} min',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11)),
                    Text('${country.discoveredCount}/4 discovered',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'OPEN FOCUS FLORA',
            onPressed: onOpen ??
                () => Navigator.pushNamed(context, AppRoutes.focusFlora),
          ),
        ],
      ),
    );
  }
}

class FocusWeeklyGardenCarouselCard extends StatelessWidget {
  const FocusWeeklyGardenCarouselCard({super.key});

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusProvider>();
    final weeklyPlants = focus.plantsDiscoveredThisWeek;
    final previewPlants = weeklyPlants.isNotEmpty
        ? weeklyPlants
        : focus.discoveredPlants.take(4).toList();
    final isPreview = weeklyPlants.isEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const DetailTopBar(),
        const SizedBox(height: 22),
        Text('Your weekly garden',
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(
          isPreview
              ? 'A preview of how this week can bloom.'
              : 'Every focus session helped this garden grow.',
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: context.isDarkMode
                  ? const [Color(0xFF20272A), Color(0xFF19201F)]
                  : const [Color(0xFFE7F8F0), Color(0xFFF8F3E5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(29),
            border: Border.all(color: AppColors.green.withValues(alpha: .18)),
          ),
          child: Column(children: [
            Row(children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: context.appCard.withValues(alpha: .72),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  isPreview ? 'GARDEN PREVIEW' : 'GROWN THIS WEEK',
                  style: const TextStyle(
                      color: AppColors.green,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .6),
                ),
              ),
              const Spacer(),
              const Icon(Icons.wb_sunny_outlined,
                  color: AppColors.yellow, size: 22),
            ]),
            const SizedBox(height: 18),
            if (previewPlants.isEmpty)
              const GraphicPlaceholder(
                label: 'Complete a focus session\nto grow your first flower',
                height: 238,
                icon: Icons.local_florist_outlined,
              )
            else
              SizedBox(
                height: 238,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Positioned(
                      bottom: 2,
                      left: 8,
                      right: 8,
                      child: Container(
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.green.withValues(alpha: .16),
                          borderRadius: const BorderRadius.all(
                            Radius.elliptical(180, 38),
                          ),
                        ),
                      ),
                    ),
                    for (var index = 0;
                        index < previewPlants.length && index < 4;
                        index++)
                      Positioned(
                        left: 6 + index * 76,
                        bottom: index.isEven ? 18 : 4,
                        child: AnimatedScale(
                          scale: 1,
                          duration: Duration(milliseconds: 350 + index * 90),
                          curve: Curves.easeOutBack,
                          child: SizedBox(
                            width: 82,
                            child: Column(children: [
                              SizedBox(
                                height: 140 + (index.isOdd ? 16 : 0),
                                child: _PlantArtwork(
                                  plant: previewPlants[index],
                                  height: 156,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                previewPlants[index].name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 9, fontWeight: FontWeight.w600),
                              ),
                            ]),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: _GardenMetric(
                  value: '${weeklyPlants.length}',
                  label: 'new blooms',
                ),
              ),
              Container(width: 1, height: 34, color: context.appLine),
              Expanded(
                child: _GardenMetric(
                  value: '${focus.sessionsThisWeek}',
                  label: 'focus sessions',
                ),
              ),
              Container(width: 1, height: 34, color: context.appLine),
              Expanded(
                child: _GardenMetric(
                  value: _focusDuration(focus.focusMinutesThisWeek),
                  label: 'time invested',
                ),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'GROW YOUR GARDEN',
          onPressed: () => Navigator.pushNamed(context, AppRoutes.focusSession),
        ),
      ]),
    );
  }
}

class _GardenMetric extends StatelessWidget {
  const _GardenMetric({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value,
            maxLines: 1,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(label,
            maxLines: 1,
            style: const TextStyle(color: AppColors.muted, fontSize: 8)),
      ]);
}

class FocusFloraScreen extends StatelessWidget {
  const FocusFloraScreen({super.key});

  @override
  Widget build(BuildContext context) => const FocusMinimalScreen();
}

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

  Widget buildLegacy(BuildContext context) => DefaultTabController(
        length: 2,
        child: AppPage(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 18, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Focus Flora',
                              style: TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w600)),
                          Text('Grow a world with every session',
                              style: TextStyle(
                                  color: AppColors.muted, fontSize: 10)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Start focus session',
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.focusSession),
                      icon: const Icon(Icons.timer_outlined),
                    ),
                  ],
                ),
              ),
              Container(
                height: 46,
                margin: const EdgeInsets.fromLTRB(22, 18, 22, 4),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: context.isDarkMode
                      ? const Color(0xFF202027)
                      : const Color(0xFFF0F0EE),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: TabBar(
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: context.isDarkMode ? Colors.white : AppColors.ink,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  labelColor: context.isDarkMode ? AppColors.ink : Colors.white,
                  unselectedLabelColor: AppColors.muted,
                  labelStyle: const TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w700),
                  tabs: const [
                    Tab(text: 'GARDEN'),
                    Tab(text: 'WORLD'),
                  ],
                ),
              ),
              const Expanded(
                child: TabBarView(
                  children: [
                    _FloraGardenTab(),
                    _FloraWorldTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _FloraGardenTab extends StatelessWidget {
  const _FloraGardenTab();

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusProvider>();
    final country = focus.currentCountry;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
                child: FocusStatPill(
                    icon: Icons.local_fire_department_rounded,
                    value: '${focus.currentStreak}',
                    label: 'day streak',
                    tint: AppColors.yellow)),
            const SizedBox(width: 8),
            Expanded(
                child: FocusStatPill(
                    icon: Icons.schedule_rounded,
                    value: _focusDuration(focus.focusMinutesThisWeek),
                    label: 'this week',
                    tint: AppColors.blue)),
            const SizedBox(width: 8),
            Expanded(
                child: FocusStatPill(
                    icon: Icons.local_florist_rounded,
                    value: '${focus.discoveredPlants.length}',
                    label: 'discovered',
                    tint: AppColors.green)),
          ]),
          const SizedBox(height: 18),
          FocusCountryHeroCard(
            country: country,
            onOpen: () => DefaultTabController.of(context).animateTo(1),
          ),
          const SizedBox(height: 28),
          Row(children: [
            Text('Your journey',
                style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            Text('${country.discoveredCount} of ${country.totalPlants}',
                style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          ]),
          const SizedBox(height: 5),
          const Text('Complete focus sessions to reveal every plant.',
              style: TextStyle(color: AppColors.muted, fontSize: 11)),
          const SizedBox(height: 16),
          for (var index = 0; index < country.plants.length; index++) ...[
            FocusJourneyNodeCard(
              plant: country.plants[index],
              index: index,
              isCurrent: country.plants[index].id == focus.currentPlant.id,
              onFocus: () =>
                  Navigator.pushNamed(context, AppRoutes.focusSession),
            ),
            _JourneyConnector(completed: country.plants[index].discovered),
          ],
          FocusCountryRewardCard(country: country),
          const SizedBox(height: 26),
          FocusWeeklyFloraCard(plants: focus.plantsDiscoveredThisWeek),
          const SizedBox(height: 14),
          FocusCollectionPreviewCard(
            plants: focus.discoveredPlants,
            countriesStarted: focus.countries
                .where((item) => item.discoveredCount > 0)
                .length,
            onOpen: () => DefaultTabController.of(context).animateTo(1),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'FOCUS NOW',
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.focusSession),
          ),
        ],
      ),
    );
  }
}

class FocusStatPill extends StatelessWidget {
  const FocusStatPill({
    required this.icon,
    required this.value,
    required this.label,
    required this.tint,
    super.key,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
        decoration: BoxDecoration(
          color: context.appCard,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: context.appLine),
        ),
        child: Column(children: [
          Icon(icon, size: 17, color: tint),
          const SizedBox(height: 5),
          Text(value,
              maxLines: 1,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          Text(label,
              maxLines: 1,
              style: const TextStyle(color: AppColors.muted, fontSize: 8)),
        ]),
      );
}

class FocusCountryHeroCard extends StatelessWidget {
  const FocusCountryHeroCard({
    required this.country,
    required this.onOpen,
    super.key,
  });

  final FocusCountry country;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.ink, AppColors.inkSoft],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(27),
          boxShadow: const [
            BoxShadow(
                color: Color(0x22000000),
                blurRadius: 28,
                offset: Offset(0, 14)),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .09),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(country.continent.toUpperCase(),
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .8)),
            ),
            const Spacer(),
            Icon(country.isCompleted ? Icons.verified_rounded : Icons.public,
                color: country.isCompleted ? AppColors.green : Colors.white54),
          ]),
          const SizedBox(height: 20),
          Text(country.name,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(
              '${country.discoveredCount} / ${country.totalPlants} plants discovered',
              style: const TextStyle(color: Colors.white60, fontSize: 11)),
          const SizedBox(height: 16),
          _FloraProgress(value: country.progress, dark: true),
          const SizedBox(height: 16),
          Row(children: [
            for (final plant in country.plants.take(4)) ...[
              _MiniPlantThumb(plant: plant),
              const SizedBox(width: 7),
            ],
            const Spacer(),
            TextButton(
              onPressed: onOpen,
              style: TextButton.styleFrom(foregroundColor: AppColors.green),
              child: const Text('VIEW WORLD', style: TextStyle(fontSize: 10)),
            ),
          ]),
        ]),
      );
}

class FocusJourneyNodeCard extends StatelessWidget {
  const FocusJourneyNodeCard({
    required this.plant,
    required this.index,
    required this.isCurrent,
    required this.onFocus,
    super.key,
  });

  final FocusPlant plant;
  final int index;
  final bool isCurrent;
  final VoidCallback onFocus;

  @override
  Widget build(BuildContext context) {
    final discovered = plant.discovered;
    final locked = !discovered && !isCurrent;
    final accent = discovered
        ? AppColors.green
        : isCurrent
            ? AppColors.yellow
            : AppColors.muted;
    final status = discovered
        ? 'Discovered'
        : isCurrent
            ? 'Growing · ${plant.minutesRemaining} min left'
            : 'Locked';
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      margin: EdgeInsets.only(
          left: index.isOdd ? 20 : 0, right: index.isEven ? 20 : 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
            color: isCurrent
                ? AppColors.yellow.withValues(alpha: .75)
                : context.appLine,
            width: isCurrent ? 1.5 : 1),
        boxShadow: isCurrent
            ? const [
                BoxShadow(
                    color: Color(0x22FFB63F),
                    blurRadius: 24,
                    offset: Offset(0, 10))
              ]
            : null,
      ),
      child: Opacity(
        opacity: locked ? .58 : 1,
        child: Column(children: [
          Row(children: [
            Stack(children: [
              SizedBox(
                width: 72,
                height: 72,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: _PlantArtwork(plant: plant, height: 72),
                ),
              ),
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  width: 23,
                  height: 23,
                  decoration:
                      BoxDecoration(color: accent, shape: BoxShape.circle),
                  child: Icon(
                    discovered
                        ? Icons.check_rounded
                        : isCurrent
                            ? Icons.bolt_rounded
                            : Icons.lock_rounded,
                    size: 14,
                    color:
                        discovered || isCurrent ? AppColors.ink : Colors.white,
                  ),
                ),
              ),
            ]),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('STEP ${index + 1}  ·  ${_rarityLabel(plant.rarity)}',
                        style: TextStyle(
                            color: accent,
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .4)),
                    const SizedBox(height: 5),
                    Text(plant.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(status,
                          key: ValueKey(status),
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 10)),
                    ),
                  ]),
            ),
          ]),
          if (isCurrent) ...[
            const SizedBox(height: 14),
            _FloraProgress(value: plant.progress),
            const SizedBox(height: 8),
            Row(children: [
              Text(
                  '${plant.accumulatedFocusMinutes} / ${plant.requiredFocusMinutes} min',
                  style: const TextStyle(color: AppColors.muted, fontSize: 9)),
              const Spacer(),
              FilledButton.icon(
                onPressed: onFocus,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.ink,
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.timer_outlined, size: 14),
                label: const Text('FOCUS NOW', style: TextStyle(fontSize: 9)),
              ),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _JourneyConnector extends StatelessWidget {
  const _JourneyConnector({required this.completed});
  final bool completed;

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 3,
          height: 24,
          decoration: BoxDecoration(
            color: completed ? AppColors.green : context.appLine,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      );
}

class FocusCountryRewardCard extends StatelessWidget {
  const FocusCountryRewardCard({required this.country, super.key});
  final FocusCountry country;

  @override
  Widget build(BuildContext context) => SoftCard(
        padding: const EdgeInsets.all(15),
        borderRadius: 22,
        child: Row(children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: (country.isCompleted ? AppColors.green : AppColors.purple)
                  .withValues(alpha: .13),
              shape: BoxShape.circle,
            ),
            child: country.isCompleted && country.stampAssetPath != null
                ? Padding(
                    padding: const EdgeInsets.all(8),
                    child: Image.asset(country.stampAssetPath!,
                        fit: BoxFit.contain))
                : Icon(
                    country.isCompleted
                        ? Icons.workspace_premium_rounded
                        : Icons.lock_rounded,
                    color: country.isCompleted
                        ? AppColors.green
                        : AppColors.muted),
          ),
          const SizedBox(width: 13),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const Text('COUNTRY REWARD',
                    style: TextStyle(
                        color: AppColors.purple,
                        fontSize: 8,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${country.name} stamp',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                Text(
                    country.isCompleted
                        ? 'Added to your passport'
                        : 'Discover all 4 plants to unlock',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 10)),
              ])),
        ]),
      );
}

class FocusWeeklyFloraCard extends StatelessWidget {
  const FocusWeeklyFloraCard({required this.plants, super.key});
  final List<FocusPlant> plants;

  @override
  Widget build(BuildContext context) => SoftCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("This week's flora",
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 5),
          Text(
              plants.isEmpty
                  ? 'Your next discovery will bloom here.'
                  : '${plants.length} new discoveries',
              style: const TextStyle(color: AppColors.muted, fontSize: 10)),
          const SizedBox(height: 15),
          if (plants.isEmpty)
            Container(
              height: 68,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.green.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(17),
              ),
              child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.eco_outlined, color: AppColors.green),
                    SizedBox(width: 8),
                    Text('Keep growing',
                        style: TextStyle(color: AppColors.muted, fontSize: 11)),
                  ]),
            )
          else
            Row(children: [
              for (final plant in plants.take(4)) ...[
                _MiniPlantThumb(plant: plant, size: 58),
                const SizedBox(width: 8),
              ],
            ]),
        ]),
      );
}

class FocusCollectionPreviewCard extends StatelessWidget {
  const FocusCollectionPreviewCard({
    required this.plants,
    required this.countriesStarted,
    required this.onOpen,
    super.key,
  });
  final List<FocusPlant> plants;
  final int countriesStarted;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => SoftCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text('My Flora Collection',
                    style: Theme.of(context).textTheme.titleMedium)),
            IconButton(
                onPressed: onOpen,
                icon: const Icon(Icons.arrow_forward_rounded, size: 20)),
          ]),
          Text(
              '${plants.length} plants discovered  ·  $countriesStarted countries started',
              style: const TextStyle(color: AppColors.muted, fontSize: 10)),
          if (plants.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(children: [
              for (final plant in plants.take(4)) ...[
                _MiniPlantThumb(plant: plant, size: 52),
                const SizedBox(width: 7),
              ],
            ]),
          ],
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onOpen,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('OPEN COLLECTION'),
          ),
        ]),
      );
}

class _MiniPlantThumb extends StatelessWidget {
  const _MiniPlantThumb({required this.plant, this.size = 38});
  final FocusPlant plant;
  final double size;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: plant.discovered ? 1 : .38,
        child: Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color:
                Colors.white.withValues(alpha: context.isDarkMode ? .08 : .12),
            borderRadius: BorderRadius.circular(size * .3),
            border: Border.all(
                color: context.isDarkMode ? Colors.white12 : context.appLine),
          ),
          child: plant.hasAsset
              ? Image.asset(plant.assetPath!, fit: BoxFit.contain)
              : const Icon(Icons.eco_outlined,
                  color: AppColors.muted, size: 18),
        ),
      );
}

String _rarityLabel(FocusPlantRarity rarity) => switch (rarity) {
      FocusPlantRarity.common => 'COMMON',
      FocusPlantRarity.uncommon => 'UNCOMMON',
      FocusPlantRarity.rare => 'RARE',
      FocusPlantRarity.special => 'SPECIAL',
    };

class _FloraWorldTab extends StatelessWidget {
  const _FloraWorldTab();

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusProvider>();
    final countries = focus.countries;
    final currentIndex =
        countries.indexWhere((item) => item.id == focus.currentCountry.id);
    final journey = [
      ...countries.skip(currentIndex),
      ...countries.take(currentIndex),
    ];

    const previewUnlockedCountries = 4;
    var pathOpen = true;
    final unlocked = <bool>[];
    for (var index = 0; index < journey.length; index++) {
      final country = journey[index];
      unlocked.add(pathOpen || index < previewUnlockedCountries);
      pathOpen = pathOpen && country.isCompleted;
    }
    final activeIndex =
        journey.indexWhere((country) => country.id == focus.currentCountry.id);

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 34),
      children: [
        Text('Explore the world',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 5),
        const Text(
          'Discover all 4 plants to unlock your next destination.',
          style: TextStyle(color: AppColors.muted, fontSize: 11),
        ),
        const SizedBox(height: 18),
        SoftCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            const Icon(Icons.public_rounded, color: AppColors.green),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${focus.discoveredPlants.length} plants collected',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    Text(
                        '${focus.countries.where((c) => c.isCompleted).length} countries completed',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 9)),
                  ]),
            ),
            Text('${journey.length} destinations',
                style: const TextStyle(color: AppColors.muted, fontSize: 9)),
          ]),
        ),
        const SizedBox(height: 22),
        LayoutBuilder(builder: (context, constraints) {
          return CustomPaint(
            painter: _WorldPathPainter(
              count: journey.length,
              width: constraints.maxWidth,
              unlocked: unlocked,
              lineColor: context.appLine,
            ),
            child: Column(
              children: [
                for (var index = 0; index < journey.length; index++)
                  SizedBox(
                    height: 152,
                    child: Align(
                      alignment: index.isEven
                          ? const Alignment(-.68, 0)
                          : const Alignment(.68, 0),
                      child: FocusCountryJourneyNode(
                        country: journey[index],
                        unlocked: unlocked[index],
                        active: index == activeIndex,
                        step: index + 1,
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class FocusCountryJourneyNode extends StatelessWidget {
  const FocusCountryJourneyNode({
    required this.country,
    required this.unlocked,
    required this.active,
    required this.step,
    super.key,
  });

  final FocusCountry country;
  final bool unlocked;
  final bool active;
  final int step;

  @override
  Widget build(BuildContext context) {
    final completed = country.isCompleted;
    final color = completed
        ? AppColors.green
        : active
            ? AppColors.yellow
            : unlocked
                ? AppColors.blue
                : context.appLine;

    return Semantics(
      label:
          '${country.name}, ${completed ? 'completed' : active ? 'active' : 'locked'}',
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: context.appCard,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: active ? 5 : 4),
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0x33FFB63F),
                      blurRadius: 28,
                      offset: Offset(0, 12),
                    ),
                  ]
                : const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 18,
                      offset: Offset(0, 9),
                    ),
                  ],
          ),
          child: Stack(alignment: Alignment.center, children: [
            Icon(
              completed
                  ? Icons.verified_rounded
                  : active
                      ? Icons.local_florist_rounded
                      : unlocked
                          ? Icons.public_rounded
                          : Icons.lock_rounded,
              size: 32,
              color: completed
                  ? AppColors.green
                  : active
                      ? AppColors.yellow
                      : unlocked
                          ? AppColors.blue
                          : AppColors.muted,
            ),
            Positioned(
              top: 7,
              right: 7,
              child: Container(
                width: 23,
                height: 23,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: context.appCard, width: 2),
                ),
                child: Text('$step',
                    style: TextStyle(
                        color: unlocked ? AppColors.ink : AppColors.muted,
                        fontSize: 8,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        Text(country.name,
            style: TextStyle(
                color: unlocked ? context.appText : AppColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w700)),
        Text(
          completed
              ? 'Completed'
              : active
                  ? '${country.discoveredCount}/4 plants'
                  : unlocked
                      ? 'Available'
                      : 'Locked',
          style: TextStyle(
              color: completed
                  ? AppColors.green
                  : active
                      ? AppColors.yellow
                      : unlocked
                          ? AppColors.blue
                          : AppColors.muted,
              fontSize: 9),
        ),
      ]),
    );
  }
}

class _WorldPathPainter extends CustomPainter {
  const _WorldPathPainter({
    required this.count,
    required this.width,
    required this.unlocked,
    required this.lineColor,
  });

  final int count;
  final double width;
  final List<bool> unlocked;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index < count - 1; index++) {
      final start =
          Offset(index.isEven ? width * .16 : width * .84, index * 152 + 76);
      final end = Offset(
          index.isEven ? width * .84 : width * .16, (index + 1) * 152 + 76);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(start.dx, start.dy + 75, end.dx, end.dy - 75, end.dx, end.dy);
      canvas.drawPath(
        path,
        Paint()
          ..color = unlocked[index + 1] ? AppColors.green : lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WorldPathPainter oldDelegate) =>
      oldDelegate.count != count ||
      oldDelegate.width != width ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.unlocked != unlocked;
}

class _PlantArtwork extends StatelessWidget {
  const _PlantArtwork(
      {required this.plant, required this.height, this.dark = false});
  final FocusPlant plant;
  final double height;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    if (plant.hasAsset) {
      return SizedBox(
        width: double.infinity,
        height: height,
        child: Image.asset(plant.assetPath!, fit: BoxFit.contain),
      );
    }
    return GraphicPlaceholder(
      label: '${plant.name}\nArtwork coming soon',
      height: height,
      dark: dark,
      icon: Icons.local_florist_outlined,
    );
  }
}

class _FloraProgress extends StatelessWidget {
  const _FloraProgress({required this.value, this.dark = false});
  final double value;
  final bool dark;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          minHeight: 8,
          value: value,
          color: AppColors.green,
          backgroundColor: dark
              ? Colors.white.withValues(alpha: .12)
              : AppColors.green.withValues(alpha: .14),
        ),
      );
}

class FocusSessionScreen extends StatefulWidget {
  const FocusSessionScreen({super.key});

  @override
  State<FocusSessionScreen> createState() => _FocusSessionScreenState();
}

class _FocusSessionScreenState extends State<FocusSessionScreen> {
  Duration? _endedEarlyAfter;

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
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: const Text('Done'),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _endedEarlyAfter = null);
                    focus.start();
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
        1 - focus.remaining.inSeconds / FocusProvider.sessionLength.inSeconds;
    final paused = !focus.isRunning && progress > 0;
    return AppPage(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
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
              Text('$minutes:$seconds',
                  style: const TextStyle(
                    fontSize: 62,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -3,
                  )),
              const SizedBox(height: 7),
              Text(
                  focus.isRunning
                      ? 'Stay with one thing at a time.'
                      : paused
                          ? 'Taking a break.'
                          : 'Ready when you are.',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13)),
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
                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: focus.isRunning ? focus.pause : focus.start,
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
                        if (focus.isRunning) focus.pause();
                        final elapsed =
                            FocusProvider.sessionLength - focus.remaining;
                        focus.finish();
                        if (elapsed > Duration.zero &&
                            elapsed < FocusProvider.sessionLength) {
                          setState(() => _endedEarlyAfter = elapsed);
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

class FocusStatsPage extends StatelessWidget {
  const FocusStatsPage({super.key, this.embedded = false});
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusProvider>();
    final content = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!embedded) ...[
            const DetailTopBar(),
            StorageRetryNotice(
                error: focus.storageError, onRetry: focus.retryStorage),
            const SizedBox(height: 24),
          ] else
            const SizedBox(height: 12),
          const Center(
              child: Text('Focus this week',
                  style: TextStyle(color: AppColors.muted, fontSize: 12))),
          const SizedBox(height: 4),
          Center(
            child: Text(_focusDuration(focus.weeklyTotalMinutes),
                style:
                    const TextStyle(fontSize: 40, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 22),
          _FocusWeeklyChart(minutes: focus.weeklyMinutes),
          const SizedBox(height: 20),
          SoftCard(
            child: Row(
              children: [
                Expanded(
                    child: _FocusStat(
                        value: '${focus.sessionsCompleted}',
                        label: 'Sessions',
                        tint: AppColors.blue)),
                Container(width: 1, height: 46, color: context.appLine),
                Expanded(
                    child: _FocusStat(
                        value: '${focus.currentStreak} days',
                        label: 'Streak',
                        tint: AppColors.green)),
                Container(width: 1, height: 46, color: context.appLine),
                Expanded(
                    child: _FocusStat(
                        value: '${focus.bestDayMinutes} min',
                        label: 'Best day',
                        tint: AppColors.yellow)),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: AppColors.ink, borderRadius: BorderRadius.circular(25)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.terrain_rounded, color: AppColors.green, size: 28),
                SizedBox(height: 16),
                Text('You reached Base Camp II',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600)),
                SizedBox(height: 5),
                Text('Next checkpoint in 35 min',
                    style: TextStyle(color: Colors.white60, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
    if (embedded) return content;
    return AppPage(child: content);
  }
}

class _FocusStat extends StatelessWidget {
  const _FocusStat(
      {required this.value, required this.label, required this.tint});
  final String value;
  final String label;
  final Color tint;
  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value,
            style: TextStyle(
                color: tint, fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(color: AppColors.muted, fontSize: 10)),
      ]);
}

class _FocusWeeklyChart extends StatelessWidget {
  const _FocusWeeklyChart({required this.minutes});
  final List<int> minutes;
  @override
  Widget build(BuildContext context) {
    final maxMinutes = minutes.reduce(math.max).toDouble();
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return SoftCard(
      child: SizedBox(
        height: 150,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(7, (index) {
            final value = minutes[index];
            return Expanded(
                child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('$value',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 9)),
                const SizedBox(height: 6),
                Container(
                  height: 16 + 78 * value / maxMinutes,
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                      color: AppColors.green,
                      borderRadius: BorderRadius.circular(8)),
                ),
                const SizedBox(height: 7),
                Text(labels[index],
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 10)),
              ],
            ));
          }),
        ),
      ),
    );
  }
}

String _focusDuration(int minutes) => minutes >= 60
    ? '${minutes ~/ 60}h ${minutes.remainder(60).toString().padLeft(2, '0')}m'
    : '$minutes min';
