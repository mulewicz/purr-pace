import 'package:material_ui/material_ui.dart';
import '../../models/settings/settings_models.dart';
import '../../repositories/account_local_store.dart';
import '../../repositories/settings_repository.dart';
import '../shared/stored_settings_controller.dart';

export '../../models/settings/settings_models.dart' show CalendarKind;

extension CalendarKindUi on CalendarKind {
  String get title {
    switch (this) {
      case CalendarKind.work:
        return 'Work / School';
      case CalendarKind.period:
        return 'Period tracker';
      case CalendarKind.sport:
        return 'Sport';
      case CalendarKind.weather:
        return 'Weather analysis';
    }
  }

  IconData get icon {
    switch (this) {
      case CalendarKind.work:
        return Icons.work_outline_rounded;
      case CalendarKind.period:
        return Icons.favorite_rounded;
      case CalendarKind.sport:
        return Icons.directions_run_rounded;
      case CalendarKind.weather:
        return Icons.cloud_outlined;
    }
  }

  Color get color {
    switch (this) {
      case CalendarKind.work:
        return const Color(0xFF111318);
      case CalendarKind.period:
        return const Color(0xFFE96C9A);
      case CalendarKind.sport:
        return const Color(0xFF4CAF50);
      case CalendarKind.weather:
        return const Color(0xFF5EA3F7);
    }
  }
}

class CalendarSettingsProvider
    extends StoredSettingsController<CalendarSettingsSnapshot> {
  CalendarSettingsProvider(
      {AccountLocalStore? store,
      SettingsRepository<CalendarSettingsSnapshot>? repository})
      : super(
            repository: repository ??
                CalendarSettingsRepository(
                    store: store ?? AccountLocalStore.guest()),
            initialValue: CalendarSettingsSnapshot(),
            label: 'Calendar settings');
  bool isEnabled(CalendarKind kind) => value.enabled.contains(kind);
  CalendarKind get selected => value.selected;
  List<CalendarKind> get visibleCalendars =>
      CalendarKind.values.where(isEnabled).toList();
  Future<void> select(CalendarKind kind) =>
      change((state) => state.select(kind));
  Future<void> setEnabled(CalendarKind kind, bool enabled) =>
      change((state) => state.setEnabled(kind, enabled));
}
