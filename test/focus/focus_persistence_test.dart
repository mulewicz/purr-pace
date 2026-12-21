import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/focus/focus_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('focus startup actions preserve already saved sessions', () async {
    final original = FocusProvider();
    await original.ready;
    original.addCompletedFocusSession(25);
    await Future<void>.delayed(Duration.zero);
    final restored = FocusProvider();
    restored.addCompletedFocusSession(10);
    await restored.ready;
    expect(restored.totalFocusMinutes, 35);
    expect(restored.focusSessions, hasLength(2));
    original.dispose();
    restored.dispose();
  });

  test('invalid saved focus state cannot partially restore counters', () async {
    SharedPreferences.setMockInitialValues({
      'guest_v1/focus_state_v2': jsonEncode({
        'todayMinutes': 90,
        'totalMinutes': -10,
        'weeklyMinutes': [1, 2],
      })
    });
    final focus = FocusProvider();
    addTearDown(focus.dispose);
    await focus.ready;
    expect(focus.totalFocusMinutes, 0);
    expect(focus.todayFocusMinutes, 0);
  });
}
