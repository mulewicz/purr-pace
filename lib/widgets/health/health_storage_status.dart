import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/health/health_provider.dart';

class HealthStorageStatus extends StatefulWidget {
  const HealthStorageStatus({super.key});
  @override
  State<HealthStorageStatus> createState() => _HealthStorageStatusState();
}

class _HealthStorageStatusState extends State<HealthStorageStatus> {
  bool _retrying = false;
  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    if (health.isLoadingLocal) {
      return const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: LinearProgressIndicator(
              semanticsLabel: 'Loading saved health data'));
    }
    final error = health.storageError;
    if (error == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(error,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer)),
        TextButton(
            onPressed: _retrying
                ? null
                : () async {
                    setState(() => _retrying = true);
                    try {
                      await health.retryLocalSave();
                    } catch (_) {
                      // The provider retains the entries and exposes the current error.
                    } finally {
                      if (mounted) setState(() => _retrying = false);
                    }
                  },
            child: Text(_retrying ? 'Retrying…' : 'Try again')),
      ]),
    );
  }
}
