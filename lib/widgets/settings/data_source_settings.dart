import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/health_provider.dart';
import '../../theme.dart';
import 'settings_sheet.dart';

void showSettingsDataSources(BuildContext context) {
  showSettingsSheet(
    context,
    title: 'Data sources',
    subtitle: 'Choose where the app can read your health information.',
    builder: (_) => Consumer<HealthProvider>(
      builder: (context, health, _) {
        final connected = health.appleHealthConnected;
        return Column(
          children: [
            SettingsSheetGroup(
              children: [
                _DataSourceRow(
                  icon: Icons.favorite_outline_rounded,
                  tint: AppColors.red,
                  title: 'Apple Health',
                  status: connected ? 'Connected' : 'Not connected',
                  connected: connected,
                  onTap: health.isSyncing
                      ? null
                      : () async {
                          if (connected) {
                            await health.refreshAppleHealth();
                          } else {
                            await health.connectAppleHealth();
                          }
                        },
                ),
                SettingsSheetSwitch(
                  icon: Icons.edit_note_rounded,
                  tint: AppColors.cyan,
                  title: 'Manual entries',
                  value: health.manualEntriesEnabled,
                  onChanged: (value) async {
                    health.setManualEntriesEnabled(value);
                    await health.flush();
                  },
                ),
              ],
            ),
            if (health.isSyncing) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              const Text('Syncing your latest Apple Health data…',
                  style: TextStyle(color: AppColors.muted, fontSize: 11)),
            ],
            if (health.syncError != null) ...[
              const SizedBox(height: 16),
              Text(health.syncError!,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(color: AppColors.deepRed, fontSize: 11)),
            ],
            if (health.lastSyncedAt != null) ...[
              const SizedBox(height: 16),
              Text(_lastSyncedLabel(health.lastSyncedAt!),
                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            ],
            const SizedBox(height: 16),
            const Text(
              'Apple Health imports steps, heart rate, active calories, distance, flights climbed, body temperature when available, workouts and sleep.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ],
        );
      },
    ),
  );
}

String _lastSyncedLabel(DateTime time) {
  final local = time.toLocal();
  final now = DateTime.now();
  final today = local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;
  final date = today ? 'today' : '${local.day}.${local.month}.${local.year}';
  final clock =
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  return 'Last synced $date at $clock';
}

class _DataSourceRow extends StatelessWidget {
  const _DataSourceRow({
    required this.icon,
    required this.tint,
    required this.title,
    required this.status,
    required this.connected,
    this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String status;
  final bool connected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        enabled: onTap != null,
        onTap: onTap,
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: tint, size: 19),
        ),
        title: Text(title),
        subtitle: Text(status),
        trailing: onTap == null
            ? Icon(connected ? Icons.check_circle : Icons.info_outline,
                color: connected ? AppColors.green : AppColors.muted)
            : Icon(
                connected ? Icons.refresh_rounded : Icons.chevron_right_rounded,
                color: connected ? AppColors.green : AppColors.muted),
      );
}
