import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:health_tracker_ui/providers/health/health_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Health extends Health {
  _Health({this.heartRateAt});

  final DateTime? heartRateAt;

  @override
  Future<void> configure() async {}
  @override
  Future<bool> requestAuthorization(List<HealthDataType> types,
          {List<HealthDataAccess>? permissions}) async =>
      true;
  @override
  Future<List<HealthDataPoint>> getHealthDataFromTypes({
    required List<HealthDataType> types,
    required DateTime startTime,
    required DateTime endTime,
    Map<HealthDataType, HealthDataUnit>? preferredUnits,
    List<RecordingMethod> recordingMethodsToFilter = const [],
  }) async {
    final measuredAt = heartRateAt;
    return [
      if (measuredAt != null &&
          types.contains(HealthDataType.HEART_RATE) &&
          !measuredAt.isBefore(startTime) &&
          !measuredAt.isAfter(endTime))
        HealthDataPoint(
          uuid: 'pulse',
          value: NumericHealthValue(numericValue: 72),
          type: HealthDataType.HEART_RATE,
          unit: HealthDataUnit.BEATS_PER_MINUTE,
          dateFrom: measuredAt,
          dateTo: measuredAt,
          sourcePlatform: HealthPlatformType.appleHealth,
          sourceDeviceId: 'watch',
          sourceId: 'test',
          sourceName: 'test',
        ),
      for (final type in types)
        if (type == HealthDataType.ACTIVE_ENERGY_BURNED ||
            type == HealthDataType.FLIGHTS_CLIMBED ||
            type == HealthDataType.STEPS)
          HealthDataPoint(
            uuid: type.name,
            value: NumericHealthValue(
                numericValue:
                    type == HealthDataType.ACTIVE_ENERGY_BURNED ? 250 : 8),
            type: type,
            unit: type == HealthDataType.ACTIVE_ENERGY_BURNED
                ? HealthDataUnit.KILOCALORIE
                : HealthDataUnit.COUNT,
            dateFrom: endTime.subtract(const Duration(minutes: 1)),
            dateTo: endTime,
            sourcePlatform: HealthPlatformType.appleHealth,
            sourceDeviceId: 'test',
            sourceId: 'test',
            sourceName: 'test',
          ),
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Apple Health calories exclude flights climbed', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final provider = HealthProvider(health: _Health());
    addTearDown(provider.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(await provider.connectAppleHealth(), isTrue);
    expect(provider.weeklyCalories.last, 250);
    expect(provider.weeklyFloors.last, 8);
  });

  test('Apple Health shows the latest pulse when today has no measurement',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final now = DateTime(2026, 11, 29, 12);
    final measuredAt = now.subtract(const Duration(days: 1));
    final provider = HealthProvider(
        health: _Health(heartRateAt: measuredAt), now: () => now);
    addTearDown(provider.dispose);

    await provider.ready;
    expect(await provider.connectAppleHealth(), isTrue);
    expect(provider.currentHeartRate, 72);
    expect(provider.lastHeartRateMeasuredAt, measuredAt);
    expect(provider.todayHeartRateMin, isNull);
  });

  test('manual health values reject negative and non-finite input', () {
    final provider = HealthProvider();
    addTearDown(provider.dispose);
    provider.addWater(0.25);
    provider.addWater(-1);
    provider.addWater(double.nan);
    provider.updateSteps(-10);
    provider.updateWaterGoal(0);
    expect(provider.data.water, 0.25);
    expect(provider.data.steps, 0);
    expect(provider.data.waterGoal, 2);
    expect(provider.waterHistory, hasLength(1));
    provider.resetDailyData();
    expect(provider.waterHistory, isEmpty);
  });
}
