import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/focus_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Focus Flora contains 26 countries with four plants each', () async {
    final focus = FocusProvider();
    addTearDown(focus.dispose);
    await focus.ready;

    expect(focus.countries, hasLength(26));
    expect(focus.allPlants, hasLength(104));
    expect(
        focus.countries.every((country) => country.plants.length == 4), isTrue);

    final japan = focus.getCountryById('japan')!;
    expect(japan.discoveredCount, 0);
    expect(japan.isCompleted, isFalse);
    expect(japan.stampAssetPath, 'assets/placeholders/Japan stamp.png');

    final cherryBlossom = focus.currentPlant;
    expect(cherryBlossom.name, 'Cherry Blossom');
    expect(cherryBlossom.accumulatedFocusMinutes, 0);
    expect(cherryBlossom.requiredFocusMinutes, 100);
    expect(cherryBlossom.discovered, isFalse);
    expect(cherryBlossom.assetPath, 'assets/placeholders/Cherry blossom.png');
  });

  test('completed focus minutes progress the active plant', () async {
    final focus = FocusProvider();
    addTearDown(focus.dispose);
    await focus.ready;

    focus.addCompletedFocusSession(100);

    expect(focus.currentPlant.discovered, isTrue);
    expect(focus.currentPlant.accumulatedFocusMinutes, 100);
    expect(focus.plantsDiscoveredThisWeek, hasLength(1));
    expect(focus.focusSessions.single.durationMinutes, 100);
  });

  test('weekly summary filters completed sessions by focus area', () async {
    final focus = FocusProvider();
    addTearDown(focus.dispose);
    await focus.ready;

    expect(focus.weeklySummaryLabel, 'All focus');
    expect(focus.weeklySummaryMinutes, 0);
    expect(focus.weeklySummarySessions, 0);

    focus.selectFocusArea('study');
    focus.addCompletedFocusSession(25);
    focus.selectWeeklySummaryArea('study');

    expect(focus.selectedFocusArea.label, 'Study');
    expect(focus.weeklySummaryLabel, 'Study');
    expect(focus.weeklySummaryMinutes, 25);
    expect(focus.weeklySummarySessions, 1);
  });

  test('completed focus sessions persist locally', () async {
    final focus = FocusProvider();
    addTearDown(focus.dispose);
    await focus.ready;
    focus.selectFocusArea('reading');
    focus.addCompletedFocusSession(30);
    await Future<void>.delayed(Duration.zero);

    final restored = FocusProvider();
    addTearDown(restored.dispose);
    await restored.ready;

    expect(restored.totalFocusMinutes, 30);
    expect(restored.focusSessions.single.focusAreaId, 'reading');
    expect(restored.weeklySummaryMinutes, 30);
  });
}
