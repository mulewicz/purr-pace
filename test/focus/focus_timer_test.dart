import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/focus/focus_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('focus timer uses elapsed time when callbacks are delayed',
      (tester) async {
    var now = DateTime(2026, 10, 29, 12);
    final focus = FocusProvider(now: () => now);
    addTearDown(focus.dispose);
    await tester.pump();
    await focus.ready;
    focus.start();
    now = now.add(const Duration(minutes: 10));
    await tester.pump(const Duration(seconds: 1));
    expect(focus.remaining, const Duration(minutes: 15));
    focus.pause();
    now = now.add(const Duration(minutes: 20));
    focus.start();
    now = now.add(const Duration(minutes: 15));
    await tester.pump(const Duration(seconds: 1));
    expect(focus.isRunning, isFalse);
    expect(focus.sessionsCompleted, 1);
    expect(focus.remaining, FocusProvider.sessionLength);
  });

  testWidgets('focus only credits full sessions and allows a short return',
      (tester) async {
    var now = DateTime(2026, 10, 29, 12);
    final focus = FocusProvider(now: () => now);
    addTearDown(focus.dispose);
    await tester.pump();
    await focus.ready;
    focus.start();
    now = now.add(const Duration(minutes: 2));
    expect(focus.leaveFocus(), isTrue);
    now = now.add(const Duration(seconds: 4));
    expect(focus.returnToFocus(), isNull);
    expect(focus.remaining, const Duration(minutes: 23));
    expect(focus.leaveFocus(), isTrue);
    now = now.add(const Duration(seconds: 5));
    expect(focus.returnToFocus(), const Duration(minutes: 2));
    expect(focus.sessionsCompleted, 0);
    focus.start();
    now = now.add(const Duration(minutes: 10));
    expect(focus.finish(), const Duration(minutes: 10));
    expect(focus.sessionsCompleted, 0);
    focus.start();
    now = now.add(FocusProvider.sessionLength);
    await tester.pump(const Duration(seconds: 1));
    expect(focus.sessionsCompleted, 1);
  });

  test('focus statistics roll over at midnight and after seven days', () async {
    var now = DateTime(2026, 10, 29, 12);
    final focus = FocusProvider(now: () => now);
    addTearDown(focus.dispose);
    await focus.ready;
    focus.addCompletedFocusSession(25);
    expect(focus.todayFocusMinutes, 25);
    expect(focus.currentStreak, 1);
    now = DateTime(2026, 10, 30, 12);
    expect(focus.todayFocusMinutes, 0);
    expect(focus.weeklyMinutes[5], 25);
    focus.addCompletedFocusSession(30);
    expect(focus.currentStreak, 2);
    now = DateTime(2026, 11, 6, 12);
    expect(focus.focusMinutesThisWeek, 0);
    expect(focus.currentStreak, 0);
    expect(focus.totalFocusMinutes, 55);
  });
}
