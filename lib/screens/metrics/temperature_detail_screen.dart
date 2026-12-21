import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app/app_routes.dart';
import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';

class TemperatureDetailScreen extends StatelessWidget {
  const TemperatureDetailScreen({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    final data = health.data;
    final temperatureLabel = health.hasBodyTemperature
        ? '${data.temperature.toStringAsFixed(1)} °C'
        : 'No data available';
    return AppPage(
      bottomNavigationBar: embedded
          ? null
          : HealthBottomNav(
              selectedIndex: 1,
              onHome: () => Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.home,
                (route) => false,
              ),
              onCenter: () => Navigator.pushNamed(
                context,
                AppRoutes.healthMetrics,
              ),
              onProfile: () => Navigator.pushNamed(
                context,
                AppRoutes.calendar,
              ),
            ),
      child: SingleChildScrollView(
          child: Column(
        children: [
          const DetailTopBar(),
          const SizedBox(height: 22),
          const Text(
            'Today',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
            ),
          ),
          Text(
            temperatureLabel,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Image.asset(
                  'assets/termometr.png',
                  width: 400,
                  height: 450,
                  fit: BoxFit.contain,
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TemperatureGuidePainter(context.appText),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                health.hasBodyTemperature
                    ? '${data.temperature.toStringAsFixed(1)}°'
                    : '—',
                style: const TextStyle(
                  fontSize: 44,
                  letterSpacing: -2,
                ),
              ),
            ],
          ),
          const Text('Body temperature',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 24),
        ],
      )),
    );
  }
}

class _TemperatureGuidePainter extends CustomPainter {
  const _TemperatureGuidePainter(this.textColor);

  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.muted.withValues(alpha: .55)
      ..strokeWidth = 1;
    final accent = Paint()
      ..color = AppColors.yellow.withValues(alpha: .75)
      ..strokeWidth = 1;
    final y = size.height * .58;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), accent);
    canvas.drawLine(Offset(0, y + 10), Offset(size.width * .3, y + 10), line);
    _text(canvas, 'Measurement', Offset(0, y - 20));
    _text(canvas, '°C', Offset(size.width - 24, y - 20));
  }

  void _text(Canvas canvas, String text, Offset at) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: textColor, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _TemperatureGuidePainter oldDelegate) =>
      oldDelegate.textColor != textColor;
}
