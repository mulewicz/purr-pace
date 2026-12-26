import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:health_tracker_ui/services/health/apple_health_export.dart';
import 'package:health_tracker_ui/services/health/health_sync_service.dart';
import 'package:health_tracker_ui/services/health/imported_activity_summary.dart';

void main() {
  test('reads Apple Health ZIP and estimates overlapping step counts', () {
    final now = DateTime.parse('2026-12-01T22:00:00Z').toLocal();
    final day = DateTime(now.year, now.month, now.day);
    final start = day.add(const Duration(hours: 8));
    final end = start.add(const Duration(minutes: 10));
    final xml = utf8.encode('''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE HealthData [<!ELEMENT HealthData (Record*)>]>
<HealthData>
<Record type="HKQuantityTypeIdentifierStepCount" sourceName="iPhone" startDate="${start.toIso8601String()}" endDate="${end.toIso8601String()}" value="100"/>
<Record type="HKQuantityTypeIdentifierStepCount" sourceName="Watch" startDate="${start.toIso8601String()}" endDate="${end.toIso8601String()}" value="120"/>
<Record type="HKQuantityTypeIdentifierHeartRate" sourceName="Watch" startDate="${end.toIso8601String()}" endDate="${end.toIso8601String()}" value="72"/>
<Record type="HKCategoryTypeIdentifierSleepAnalysis" sourceName="Watch" startDate="${day.toIso8601String()}" endDate="${start.toIso8601String()}" value="HKCategoryValueSleepAnalysisAsleepCore"/>
</HealthData>
''');
    final archive = Archive()
      ..addFile(ArchiveFile('apple_health_export/export.xml', xml.length, xml));
    final bytes = Uint8List.fromList(ZipEncoder().encode(archive)!);

    final points =
        parseAppleHealthExport(bytes, day.add(const Duration(hours: 12)));
    expect(points.map((point) => point.type), [
      HealthDataType.STEPS,
      HealthDataType.STEPS,
      HealthDataType.HEART_RATE,
      HealthDataType.SLEEP_LIGHT,
    ]);
    expect(importedStepCount(points.take(2).toList(), day), 120);
    expect(DateTime.tryParse('2026-12-01 08:00:00 +0100'),
        DateTime.utc(2026, 12, 1, 7));
  });

  test('summarizes synced active calories on their local activity day', () {
    final today = DateTime(2026, 12, 4);
    final yesterday = DateTime(2026, 12, 3);

    Map<String, Object> aggregate(
            String type, num value, DateTime start, DateTime end) =>
        {
          'id': 'healthkit:aggregate:$type:${start.millisecondsSinceEpoch}',
          'type': type,
          'value': value,
          'start': start.millisecondsSinceEpoch,
          'end': end.millisecondsSinceEpoch,
          'source': 'Apple Health',
        };

    final points = healthSyncPoints([
      aggregate('active_energy_burned', 245.6, yesterday, today),
      aggregate('active_energy_burned', 120.2, today, DateTime(2026, 12, 5)),
      aggregate('step_count', 1500, yesterday, today),
    ]);
    final summary = summarizeImportedActivity(points, today);

    expect(summary.weeklyCalories, [0, 0, 0, 0, 0, 246, 120]);
    expect(summary.stepCounts, {yesterday: 1500});
    expect(summary.activeDays, 1);
    expect(summary.streakDays, 1);
    expect(summary.exerciseMinutes, 0);
  });

  test('HealthySync keeps pre-midnight stages with the morning of waking', () {
    final day = DateTime(2026, 12, 25);
    Map<String, Object> stage(int value, int start, int end) => {
          'id': 'healthkit:$start',
          'type': 'sleep_analysis',
          'value': value,
          'start': day.add(Duration(hours: start)).millisecondsSinceEpoch,
          'end': day.add(Duration(hours: end)).millisecondsSinceEpoch,
          'source': 'Watch',
        };
    final nights = sleepByWakeDay(healthSyncPoints([
      stage(5, 1, 7),
      stage(3, -2, -1),
      stage(4, -1, 1),
      stage(1, -25, -17),
    ]));
    expect(nights[day]!.map((p) => p.type), [
      HealthDataType.SLEEP_LIGHT,
      HealthDataType.SLEEP_DEEP,
      HealthDataType.SLEEP_REM,
    ]);
    expect(nights[day]!.last.dateTo.difference(nights[day]!.first.dateFrom),
        const Duration(hours: 9));
    expect(nights[DateTime(2026, 12, 24)], hasLength(1));
  });
}
