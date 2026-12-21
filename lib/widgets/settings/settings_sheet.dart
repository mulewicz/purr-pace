import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../shared/storage_retry_notice.dart';

Future<void> showSettingsSheet(
  BuildContext context, {
  required String title,
  required String subtitle,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
      final dark = Theme.of(context).brightness == Brightness.dark;
      return AnimatedPadding(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: (MediaQuery.sizeOf(context).height - bottomInset) * .88,
          ),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1B1B21) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: dark ? Colors.white24 : AppColors.line,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(subtitle,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 12)),
                const SizedBox(height: 22),
                builder(context),
              ],
            ),
          ),
        ),
      );
    },
  );
}

void closeSettingsSheet(BuildContext context) {
  if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
    Navigator.pop(context);
  }
}

class SettingsSheetGroup extends StatelessWidget {
  const SettingsSheetGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? const Color(0xFF2A2A31) : const Color(0xFFF7F7F7),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class SettingsSheetSwitch extends StatefulWidget {
  const SettingsSheetSwitch({
    super.key,
    required this.icon,
    required this.tint,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final bool value;
  final Future<void> Function(bool) onChanged;

  @override
  State<SettingsSheetSwitch> createState() => _SettingsSheetSwitchState();
}

class _SettingsSheetSwitchState extends State<SettingsSheetSwitch> {
  bool _saving = false;
  Future<void> _change(bool value) async {
    if (_saving) return;
    setState(() => _saving = true);
    await runStorageAction(context, () => widget.onChanged(value));
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      value: widget.value,
      onChanged: _saving ? null : _change,
      activeTrackColor: widget.tint,
      secondary: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: widget.tint.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(widget.icon, color: widget.tint, size: 19),
      ),
      title: Text(widget.title, style: const TextStyle(fontSize: 14)),
    );
  }
}
