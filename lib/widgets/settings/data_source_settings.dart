import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
import '../../services/health/apple_health_file_picker.dart';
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
                if (kIsWeb) ...[
                  _HealthySyncRow(health: health),
                  _AppleHealthImportRow(health: health),
                ] else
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
              const Text(
                  kIsWeb
                      ? 'Importing Apple Health data…'
                      : 'Syncing your latest Apple Health data…',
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
              kIsWeb
                  ? 'On your iPhone, open Health → profile picture → Export All Health Data. Pick the ZIP or export.xml here. Only recent steps, pulse and sleep are saved in this browser. Step totals are estimated when device records overlap. Import a new file to update them.'
                  : 'Apple Health imports steps, heart rate, active calories, distance, flights climbed, body temperature when available, workouts and sleep.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ],
        );
      },
    ),
  );
}

class _HealthySyncRow extends StatelessWidget {
  const _HealthySyncRow({required this.health});

  final HealthProvider health;

  @override
  Widget build(BuildContext context) => _DataSourceRow(
        icon: Icons.sync_rounded,
        tint: AppColors.green,
        title: 'HealthySync',
        status: health.lastHealthySync != null
            ? _lastSyncedLabel(health.lastHealthySync!)
            : health.healthySyncConnected
                ? 'Waiting for first upload'
                : 'Connect a HealthySync backend',
        connected: health.healthySyncConnected,
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => _HealthySyncDialog(health: health),
        ),
      );
}

class _HealthySyncDialog extends StatefulWidget {
  const _HealthySyncDialog({required this.health});

  final HealthProvider health;

  @override
  State<_HealthySyncDialog> createState() => _HealthySyncDialogState();
}

class _HealthySyncDialogState extends State<_HealthySyncDialog> {
  String? _token;
  String? _message;
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) _message = 'Could not reach Purr & Pace sync. Try again.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final health = widget.health;
    return AlertDialog(
      title: const Text('Connect HealthySync'),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Choose My own backend in HealthySync. Your selected activity, pulse and sleep data will be sent to Purr & Pace and stored with your account.',
          ),
          const SizedBox(height: 12),
          const Text('Backend URL'),
          SelectableText(Uri.base.origin),
          if (_token case final token?) ...[
            const SizedBox(height: 12),
            const Text('Bearer token'),
            SelectableText(token),
            TextButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: token)),
              child: const Text('Copy token'),
            ),
          ],
          if (_message case final message?) Text(message),
          if (_busy) const LinearProgressIndicator(),
        ],
      ),
      actions: [
        if (health.healthySyncConnected) ...[
          TextButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                      await health.refreshHealthySync(reportErrors: true);
                      _message = health.lastHealthySync == null
                          ? 'No data uploaded yet.'
                          : _lastSyncedLabel(health.lastHealthySync!);
                    }),
            child: const Text('Refresh data'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                      await health.disconnectHealthySync();
                      _token = null;
                      _message = 'Disconnected. Uploaded measurements removed.';
                    }),
            child: const Text('Disconnect and delete data'),
          ),
        ],
        FilledButton(
          onPressed: _busy
              ? null
              : () => _run(() async {
                    _token = await health.createHealthySyncToken();
                  }),
          child: Text(
              health.healthySyncConnected ? 'Replace token' : 'Create token'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class _AppleHealthImportRow extends StatefulWidget {
  const _AppleHealthImportRow({required this.health});

  final HealthProvider health;

  @override
  State<_AppleHealthImportRow> createState() => _AppleHealthImportRowState();
}

class _AppleHealthImportRowState extends State<_AppleHealthImportRow> {
  bool _isPicking = false;
  String? _error;

  Future<void> _import() async {
    setState(() {
      _isPicking = true;
      _error = null;
    });
    try {
      final bytes = await pickAppleHealthFile();
      if (!mounted || bytes == null) return;
      await widget.health.importAppleHealthFile(bytes);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not import this file. Check the export and available browser storage.');
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final imported = widget.health.lastAppleHealthImport;
    return Column(
      children: [
        _DataSourceRow(
          icon: Icons.file_upload_outlined,
          tint: AppColors.red,
          title: 'Import from Apple Health',
          status: imported == null
              ? 'Choose an export file'
              : 'Imported ${MaterialLocalizations.of(context).formatShortDate(imported.toLocal())}',
          connected: imported != null,
          onTap: _isPicking || !widget.health.canImportAppleHealth
              ? null
              : _import,
        ),
        if (_error case final error?)
          Padding(
            padding: const EdgeInsets.all(12),
            child:
                Text(error, style: const TextStyle(color: AppColors.deepRed)),
          ),
      ],
    );
  }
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
