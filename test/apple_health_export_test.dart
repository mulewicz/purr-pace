import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:health_tracker_ui/services/apple_health_export.dart';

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
}
