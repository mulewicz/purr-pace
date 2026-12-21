import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
import '../shared/storage_retry_notice.dart';
import 'steps_history_chart.dart';

class StepHistoryPanel extends StatelessWidget {
  const StepHistoryPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    final values = health.weeklySteps;
    final dates = health.stepHistoryDates;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (health.isSyncing)
        const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(
                semanticsLabel: 'Importing step history')),
      StorageRetryNotice(
          error: health.stepHistoryError ?? health.syncError,
          onRetry: health.retryStepHistory),
      SizedBox(
          height: 220, child: StepsHistoryChart(values: values, dates: dates)),
      const SizedBox(height: 8),
      Text('${values.whereType<int>().length} of 7 days with step data',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, fontSize: 11)),
      if (health.supportsAppleHealth)
        TextButton.icon(
            onPressed: health.isSyncing ? null : health.retryStepHistory,
            icon: Icon(health.appleHealthConnected
                ? Icons.refresh_rounded
                : Icons.favorite_outline_rounded),
            label: Text(health.appleHealthConnected
                ? 'Refresh step history'
                : 'Import from Apple Health')),
    ]);
  }
}
