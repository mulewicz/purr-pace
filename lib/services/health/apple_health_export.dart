import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:health/health.dart';
import 'package:xml/xml_events.dart';

import '../../models/health/metric_history.dart';

const maxAppleHealthFileBytes = 100 * 1024 * 1024;

List<HealthDataPoint> parseAppleHealthExport(Uint8List bytes, DateTime now) {
  if (bytes.length > maxAppleHealthFileBytes) {
    throw const FormatException('Choose an export smaller than 100 MB.');
  }
  List<int> xml = bytes;
  if (bytes.length >= 2 && bytes[0] == 0x50 && bytes[1] == 0x4b) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final files = archive.files.where(
        (file) => file.isFile && file.name.split('/').last == 'export.xml');
    if (files.length != 1) {
      throw const FormatException('The ZIP must contain one export.xml file.');
    }
    final file = files.single;
    if (file.size > maxAppleHealthFileBytes) {
      throw const FormatException('The uncompressed export exceeds 100 MB.');
    }
    xml = file.content as List<int>;
  }
  if (xml.length > maxAppleHealthFileBytes) {
    throw const FormatException('The uncompressed export exceeds 100 MB.');
  }

  final firstDay = recentMetricDates(now.toLocal()).first;
  final earliest = DateTime(firstDay.year, firstDay.month, firstDay.day - 1);
  final points = <HealthDataPoint>[];
  final seen = <(HealthDataType, DateTime, DateTime, double, String?)>{};
  var foundRoot = false;
  for (final event in parseEvents(utf8.decode(xml),
      validateNesting: true, validateDocument: true)) {
    if (event is! XmlStartElementEvent) continue;
    if (!foundRoot) {
      if (event.name != 'HealthData') {
        throw const FormatException('Choose an export from Apple Health.');
      }
      foundRoot = true;
    }
    if (event.name != 'Record') continue;
    final attributes = {for (final a in event.attributes) a.name: a.value};
    final rawValue = attributes['value'] ?? '';
    final type = switch (attributes['type']) {
      'HKQuantityTypeIdentifierStepCount' => HealthDataType.STEPS,
      'HKQuantityTypeIdentifierActiveEnergyBurned' =>
        HealthDataType.ACTIVE_ENERGY_BURNED,
      'HKQuantityTypeIdentifierAppleExerciseTime' =>
        HealthDataType.EXERCISE_TIME,
      'HKQuantityTypeIdentifierRespiratoryRate' =>
        HealthDataType.RESPIRATORY_RATE,
      'HKQuantityTypeIdentifierHeartRate' => HealthDataType.HEART_RATE,
      'HKQuantityTypeIdentifierRestingHeartRate' =>
        HealthDataType.RESTING_HEART_RATE,
      'HKCategoryTypeIdentifierSleepAnalysis' => switch (rawValue) {
          'HKCategoryValueSleepAnalysisAsleepCore' =>
            HealthDataType.SLEEP_LIGHT,
          'HKCategoryValueSleepAnalysisAsleepDeep' => HealthDataType.SLEEP_DEEP,
          'HKCategoryValueSleepAnalysisAsleepREM' => HealthDataType.SLEEP_REM,
          'HKCategoryValueSleepAnalysisAwake' => HealthDataType.SLEEP_AWAKE,
          'HKCategoryValueSleepAnalysisAsleep' ||
          'HKCategoryValueSleepAnalysisAsleepUnspecified' =>
            HealthDataType.SLEEP_ASLEEP,
          _ => null,
        },
      _ => null,
    };
    if (type == null) continue;
    final start = _exportDate(attributes['startDate']);
    final end = _exportDate(attributes['endDate']);
    if (start == null ||
        end == null ||
        end.isBefore(start) ||
        end.isBefore(earliest) ||
        end.isAfter(now)) {
      continue;
    }
    final isSteps = type == HealthDataType.STEPS;
    final isPulse = type == HealthDataType.HEART_RATE ||
        type == HealthDataType.RESTING_HEART_RATE;
    final isEnergy = type == HealthDataType.ACTIVE_ENERGY_BURNED;
    final isExercise = type == HealthDataType.EXERCISE_TIME;
    final scale = switch ((type, attributes['unit']?.toLowerCase())) {
      (HealthDataType.ACTIVE_ENERGY_BURNED, 'kcal') => 1.0,
      (HealthDataType.ACTIVE_ENERGY_BURNED, 'kj') => 1 / 4.184,
      (HealthDataType.EXERCISE_TIME, 'min') => 1.0,
      (HealthDataType.EXERCISE_TIME, 's') => 1 / 60,
      (
        HealthDataType.ACTIVE_ENERGY_BURNED || HealthDataType.EXERCISE_TIME,
        _
      ) =>
        null,
      _ => 1.0,
    };
    if (scale == null) continue;
    final isNumeric = type == HealthDataType.RESPIRATORY_RATE ||
        isSteps ||
        isPulse ||
        isEnergy ||
        isExercise;
    final numeric = isNumeric ? double.tryParse(rawValue) : 0.0;
    final value = numeric == null ? null : numeric * scale;
    if (value == null ||
        !value.isFinite ||
        value < 0 ||
        (isPulse && value == 0)) {
      continue;
    }
    final source = attributes['sourceName'] ?? '';
    if (!seen.add((type, start, end, value, isNumeric ? null : source))) {
      continue;
    }
    points.add(HealthDataPoint(
      uuid: 'export-${points.length}',
      value: NumericHealthValue(numericValue: value),
      type: type,
      unit: switch (type) {
        HealthDataType.ACTIVE_ENERGY_BURNED => HealthDataUnit.KILOCALORIE,
        HealthDataType.RESPIRATORY_RATE =>
          HealthDataUnit.RESPIRATIONS_PER_MINUTE,
        HealthDataType.EXERCISE_TIME => HealthDataUnit.MINUTE,
        _ => isPulse ? HealthDataUnit.BEATS_PER_MINUTE : HealthDataUnit.COUNT,
      },
      dateFrom: start,
      dateTo: end,
      sourcePlatform: HealthPlatformType.appleHealth,
      sourceDeviceId: '',
      sourceId: source,
      sourceName: source,
    ));
    if (points.length > 20000) {
      throw const FormatException(
          'The export contains too many recent records.');
    }
  }
  if (points.isEmpty) {
    throw const FormatException(
        'No recent steps, pulse or sleep records found.');
  }
  return points;
}

DateTime? _exportDate(String? value) =>
    DateTime.tryParse(value ?? '')?.toLocal();

/// Estimates steps without adding simultaneous phone/watch samples together.
int? importedStepCount(List<HealthDataPoint> steps, DateTime day) =>
    importedActivityTotal(steps, day)?.round();

double? importedActivityTotal(List<HealthDataPoint> samples, DateTime day) {
  final end = DateTime(day.year, day.month, day.day + 1);
  return importedActivityTotalForInterval(samples, day, end,
      dailyAggregates: true);
}

double? importedActivityTotalForInterval(
    List<HealthDataPoint> samples, DateTime day, DateTime end,
    {bool dailyAggregates = false}) {
  final changes = <({DateTime time, double rate, bool starts})>[];
  var instant = 0.0;
  var hasData = false;
  final countsAtInstant = <DateTime, double>{};
  final dailySummaries = samples.where((point) =>
      point.uuid.startsWith('healthkit:aggregate:') &&
      !point.dateFrom.isBefore(day) &&
      point.dateFrom.isBefore(end));
  if (dailyAggregates && dailySummaries.isNotEmpty) {
    return dailySummaries.fold<double>(0, (total, point) {
      final value = (point.value as NumericHealthValue).numericValue.toDouble();
      return value > total ? value : total;
    });
  }
  for (final point in samples) {
    if (point.uuid.startsWith('healthkit:aggregate:')) continue;
    final start = point.dateFrom;
    final finish = point.dateTo;
    final count = (point.value as NumericHealthValue).numericValue.toDouble();
    if (start == finish) {
      if (!start.isBefore(day) && start.isBefore(end)) {
        final previous = countsAtInstant[start];
        if (previous == null || count > previous) {
          countsAtInstant[start] = count;
        }
        hasData = true;
      }
    } else if (start.isBefore(end) && finish.isAfter(day)) {
      final rate = count / finish.difference(start).inMilliseconds;
      changes.add(
          (time: start.isBefore(day) ? day : start, rate: rate, starts: true));
      changes.add((
        time: finish.isAfter(end) ? end : finish,
        rate: rate,
        starts: false
      ));
      hasData = true;
    }
  }
  for (final count in countsAtInstant.values) {
    instant += count;
  }
  if (!hasData) return null;
  changes.sort((a, b) => a.time.compareTo(b.time));
  final active = <double>[];
  var previous = day;
  for (final change in changes) {
    final rate = active.fold(0.0, (a, b) => a > b ? a : b);
    instant += rate * change.time.difference(previous).inMilliseconds;
    if (change.starts) {
      active.add(change.rate);
    } else {
      active.remove(change.rate);
    }
    previous = change.time;
  }
  return instant;
}
