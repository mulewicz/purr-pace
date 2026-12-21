import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app/app_routes.dart';
import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import 'detail_screens.dart';
import 'heart_overview_screen.dart';
import '../sleep/sleep_detail_screen.dart';
import '../focus/focus_screens.dart';
import '../workout/workout_screens.dart';

class HealthCarouselScreen extends StatefulWidget {
  const HealthCarouselScreen({super.key});

  @override
  State<HealthCarouselScreen> createState() => _HealthCarouselScreenState();
}

class _HealthCarouselScreenState extends State<HealthCarouselScreen> {
  final PageController _controller = PageController();

  int _currentPage = 0;

  static const _labels = [
    'Pulse',
    'Steps',
    'Water',
    'Calories',
    'Floors',
    'Sleep',
    'Focus',
    'Workouts',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goToPulse() => _goToPage(0);

  void _goToPage(int page) {
    if (!_controller.hasClients || page < 0 || page >= _labels.length) return;
    _controller.animateToPage(
      page,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      bottomNavigationBar: HealthBottomNav(
        selectedIndex: 1,
        onHome: () {
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.home,
            (route) => false,
          );
        },
        onCenter: _goToPulse,
        onProfile: () {
          Navigator.pushReplacementNamed(
            context,
            AppRoutes.calendar,
          );
        },
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Text(
            _labels[_currentPage],
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous card',
                  onPressed: _currentPage == 0
                      ? null
                      : () => _goToPage(_currentPage - 1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _labels.length,
                      (index) {
                        final selected = index == _currentPage;

                        return AnimatedContainer(
                          duration: const Duration(
                            milliseconds: 300,
                          ),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.symmetric(
                            horizontal: 3,
                          ),
                          width: selected ? 22 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: selected
                                ? (context.isDarkMode
                                    ? AppColors.yellow
                                    : AppColors.ink)
                                : context.appLine,
                            borderRadius: BorderRadius.circular(20),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next card',
                  onPressed: _currentPage == _labels.length - 1
                      ? null
                      : () => _goToPage(_currentPage + 1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: PageView(
              controller: _controller,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (page) {
                setState(() {
                  _currentPage = page;
                });
              },
              children: const [
                HeartOverviewScreen(),
                StepsDetailScreen(
                  embedded: true,
                ),
                WaterDetailScreen(
                  embedded: true,
                ),
                CaloriesDetailScreen(
                  embedded: true,
                ),
                FloorsDetailPage(),
                SleepDetailScreen(embedded: true),
                FocusSummaryCarouselCard(),
                WorkoutSummaryCarouselCard(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FloorsDetailPage extends StatelessWidget {
  const FloorsDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    final data = health.data;

    final equivalentMetres = data.floors * 3;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          const Center(
            child: Text('Floors today',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
          const SizedBox(height: 5),
          Center(
            child: Text('${data.floors} floors',
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 20),
          AnimateOnVisible(
            builder: (context, visible) => _FloorsTodayCard(
              floors: data.floors,
              metres: equivalentMetres,
              play: visible,
            ),
          ),
          const SizedBox(height: 30),
          Text('Weekly comparison',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text('Floors climbed over the last seven days',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 14),
          AnimateOnVisible(
            builder: (context, visible) => SoftCard(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: SizedBox(
                height: 160,
                child: _FloorsWeekChart(
                    values: health.weeklyFloors, play: visible),
              ),
            ),
          ),
          const SizedBox(height: 30),
          Text('Stair streak', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text('Days in a row with stairs climbed',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 14),
          _StairStreakCard(values: health.weeklyFloors),
        ],
      ),
    );
  }
}

class _FloorsTodayCard extends StatelessWidget {
  const _FloorsTodayCard({
    required this.floors,
    required this.metres,
    required this.play,
  });

  final int floors;
  final int metres;
  final bool play;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          children: [
            Image.asset(
              'assets/cat_floors.png',
              width: 150,
              height: 128,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: play ? floors.toDouble() : 0),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => Text('${value.round()}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 52,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -2)),
            ),
            const Text('floors climbed',
                style: TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 17),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(15)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.height_rounded,
                      color: AppColors.yellow, size: 19),
                  const SizedBox(width: 8),
                  Text('$floors floors ≈ $metres m',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _FloorsWeekChart extends StatelessWidget {
  const _FloorsWeekChart({required this.values, required this.play});

  final List<int> values;
  final bool play;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: play ? 1 : 0),
        duration: const Duration(milliseconds: 850),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => CustomPaint(
          painter: _FloorsWeekPainter(
              values: values,
              progress: progress,
              labelColor: context.appMutedText,
              gridColor: context.appLine),
          child: const SizedBox.expand(),
        ),
      );
}

class _FloorsWeekPainter extends CustomPainter {
  const _FloorsWeekPainter({
    required this.values,
    required this.progress,
    required this.labelColor,
    required this.gridColor,
  });

  final List<int> values;
  final double progress;
  final Color labelColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.every((value) => value == 0)) {
      final text = TextPainter(
        text: TextSpan(
          text: 'No floor data this week yet.',
          style: TextStyle(color: labelColor, fontSize: 12),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
          canvas, Offset((size.width - text.width) / 2, size.height / 2));
      return;
    }
    final chartValues = values.map((value) => value.toDouble()).toList();
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const bottom = 25.0;
    final height = size.height - bottom - 7;
    final maxValue = chartValues
        .reduce((a, b) => a > b ? a : b)
        .clamp(1.0, double.infinity)
        .toDouble();
    final gap = 8.0;
    final barWidth =
        (size.width - gap * (chartValues.length - 1)) / chartValues.length;
    final baseline = size.height - bottom;
    canvas.drawLine(Offset(0, baseline), Offset(size.width, baseline),
        Paint()..color = gridColor);
    for (var index = 0; index < chartValues.length; index++) {
      final value = chartValues[index];
      final barHeight =
          (height * value / maxValue * progress).clamp(0.0, height);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(index * (barWidth + gap), baseline - barHeight, barWidth,
            barHeight),
        const Radius.circular(6),
      );
      canvas.drawRRect(
          rect,
          Paint()
            ..color = index == chartValues.length - 1
                ? AppColors.yellow
                : AppColors.ink);
      final text = TextPainter(
        text: TextSpan(
            text: labels[index],
            style: TextStyle(color: labelColor, fontSize: 9)),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
          canvas,
          Offset(index * (barWidth + gap) + barWidth / 2 - text.width / 2,
              baseline + 8));
    }
  }

  @override
  bool shouldRepaint(covariant _FloorsWeekPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.progress != progress ||
      oldDelegate.labelColor != labelColor ||
      oldDelegate.gridColor != gridColor;
}

class _StairStreakCard extends StatelessWidget {
  const _StairStreakCard({required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) {
    final streak = values.reversed.takeWhile((value) => value > 0).length;
    return SoftCard(
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
                color: Color(0x1AFFB83D), shape: BoxShape.circle),
            child: const Icon(Icons.local_fire_department_rounded,
                color: AppColors.yellow, size: 27),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    streak == 0
                        ? 'No stair streak yet'
                        : '$streak day stair streak',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(
                    streak == 0
                        ? 'Climb stairs to start a streak.'
                        : 'Keep climbing today to extend it.',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}
