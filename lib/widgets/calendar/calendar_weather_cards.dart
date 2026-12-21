import 'package:material_ui/material_ui.dart';

import '../../providers/calendar/calendar_data_provider.dart';
import '../../app/theme.dart';

class CalendarWeatherSummaryCard extends StatelessWidget {
  const CalendarWeatherSummaryCard({
    super.key,
    required this.weather,
    required this.isLoading,
    required this.error,
    required this.onRefresh,
  });

  final WeatherInsight? weather;
  final bool isLoading;
  final String? error;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (weather == null) {
      return CalendarWeatherUnavailableCard(
        isLoading: isLoading,
        message: error ?? 'Loading your local forecast…',
        onRefresh: onRefresh,
      );
    }
    final insight = weather!;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.blueBackground,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 55,
            height: 55,
            decoration: const BoxDecoration(
                color: Colors.white54, shape: BoxShape.circle),
            child: Icon(insight.icon, color: AppColors.blue, size: 29),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${insight.temperature}° • ${insight.condition}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(insight.activityAdvice,
                    style: const TextStyle(
                        color: AppColors.inkSoft, fontSize: 11)),
              ],
            ),
          ),
          Icon(
            insight.isGoodForOutdoorActivity
                ? Icons.thumb_up_alt_outlined
                : Icons.info_outline_rounded,
            color: AppColors.blue,
          ),
        ],
      ),
    );
  }
}

class CalendarWeatherDayContent extends StatelessWidget {
  const CalendarWeatherDayContent({
    super.key,
    required this.weather,
    required this.isLoading,
    required this.error,
    required this.onRefresh,
  });

  final WeatherInsight? weather;
  final bool isLoading;
  final String? error;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (weather == null) {
      return CalendarWeatherUnavailableCard(
        isLoading: isLoading,
        message: error ?? 'Weather is available for the next 16 days.',
        onRefresh: onRefresh,
      );
    }
    final insight = weather!;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: AppColors.blueBackground,
          borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Row(
            children: [
              Icon(insight.icon, color: AppColors.blue, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(insight.condition,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 18)),
                    Text(insight.activityAdvice,
                        style: const TextStyle(
                            color: AppColors.inkSoft, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _WeatherMetric(
                  icon: Icons.device_thermostat_outlined,
                  label: 'Temp',
                  value: '${insight.temperature}°'),
              _WeatherMetric(
                  icon: Icons.water_drop_outlined,
                  label: 'Rain',
                  value: '${insight.precipitation}%'),
              _WeatherMetric(
                  icon: Icons.air_rounded,
                  label: 'Wind',
                  value: '${insight.windKph} km/h'),
              _WeatherMetric(
                  icon: Icons.wb_sunny_outlined,
                  label: 'UV',
                  value: '${insight.uv}'),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.white54, borderRadius: BorderRadius.circular(15)),
            child: Text(
              insight.isGoodForOutdoorActivity
                  ? 'Outdoor activity recommended'
                  : 'Consider an indoor workout',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class CalendarWeatherUnavailableCard extends StatelessWidget {
  const CalendarWeatherUnavailableCard({
    super.key,
    required this.isLoading,
    required this.message,
    required this.onRefresh,
  });

  final bool isLoading;
  final String message;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.blueBackground,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            const Icon(Icons.location_searching_rounded,
                color: AppColors.blue, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message,
                  style:
                      const TextStyle(color: AppColors.inkSoft, fontSize: 12)),
            ),
            IconButton(
              onPressed: isLoading ? null : onRefresh,
              icon: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, color: AppColors.blue),
            ),
          ],
        ),
      );
}

class _WeatherMetric extends StatelessWidget {
  const _WeatherMetric(
      {required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Icon(icon, color: AppColors.blue, size: 19),
            const SizedBox(height: 5),
            Text(value,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 10)),
          ],
        ),
      );
}
