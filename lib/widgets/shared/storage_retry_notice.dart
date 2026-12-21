import 'package:material_ui/material_ui.dart';

/// Keep failed form input on screen and expose a retry instead of treating the
/// failed future as a successful save/navigation.
Future<bool> runStorageAction(
    BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Could not save your changes. Please try again.'),
      ));
    }
    return false;
  }
}

/// One save per form. Failed requests can be retried; a successful request
/// remains locked until its owning form is dismissed.
class FormStorageAction {
  bool _submitted = false;
  Future<bool> run(BuildContext context, Future<void> Function() action) async {
    if (_submitted) return false;
    _submitted = true;
    final saved = await runStorageAction(context, action);
    if (!saved) _submitted = false;
    return saved;
  }
}

class StorageRetryNotice extends StatefulWidget {
  const StorageRetryNotice(
      {required this.error, required this.onRetry, super.key});
  final String? error;
  final Future<void> Function() onRetry;
  @override
  State<StorageRetryNotice> createState() => _StorageRetryNoticeState();
}

class _StorageRetryNoticeState extends State<StorageRetryNotice> {
  bool _retrying = false;
  @override
  Widget build(BuildContext context) {
    final error = widget.error;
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
                      await widget.onRetry();
                    } catch (_) {
                      // The provider retains the current error and any pending changes.
                    } finally {
                      if (mounted) setState(() => _retrying = false);
                    }
                  },
            child: Text(_retrying ? 'Retrying…' : 'Try again')),
      ]),
    );
  }
}
