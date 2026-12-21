import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/settings/app_settings_provider.dart';
import 'package:health_tracker_ui/providers/calendar/calendar_data_provider.dart';
import 'package:health_tracker_ui/providers/focus/focus_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('async restores do not notify disposed providers', () async {
    final settings = AppSettingsProvider();
    final calendar = CalendarDataProvider();
    final focus = FocusProvider();
    settings.dispose();
    calendar.dispose();
    focus.dispose();
    await Future.wait([settings.ready, calendar.ready, focus.ready]);
  });
}
