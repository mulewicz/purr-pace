/// Whole millilitres avoid rounding drift from repeatedly adding litre values.
const maxExactHealthInteger = 9007199254740991;

bool sameHealthDay(DateTime first, DateTime second) {
  final a = first.toLocal();
  final b = second.toLocal();
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

class WaterIntakeEntry {
  const WaterIntakeEntry({required this.amountMl, required this.recordedAt});
  final int amountMl;
  final DateTime recordedAt;

  Map<String, Object> toJson() => {
        'amountMl': amountMl,
        'recordedAt': recordedAt.toUtc().toIso8601String(),
      };

  factory WaterIntakeEntry.fromJson(Map<String, dynamic> json) {
    final amount = _positiveInteger(json['amountMl']);
    final rawDate = json['recordedAt'];
    if (rawDate is! String) {
      throw const FormatException('Invalid water timestamp');
    }
    final date = DateTime.tryParse(rawDate);
    // Accept only canonical timestamps produced by the app, not overflow dates.
    if (date == null || date.toUtc().toIso8601String() != rawDate) {
      throw const FormatException('Invalid water timestamp');
    }
    return WaterIntakeEntry(amountMl: amount, recordedAt: date.toLocal());
  }
}

/// Only app-owned entries/settings are persisted. Apple Health measurements
/// remain owned by the OS and are refreshed independently.
class LocalHealthState {
  LocalHealthState({
    this.stepsGoal = 10000,
    this.caloriesGoal = 500,
    this.waterGoal = 2,
    this.remindersEnabled = true,
    this.reminderMinutes = 120,
    this.manualEntriesEnabled = true,
    List<WaterIntakeEntry> waterEntries = const [],
  }) : waterEntries = List.unmodifiable(waterEntries);

  final int stepsGoal;
  final int caloriesGoal;
  final double waterGoal;
  final bool remindersEnabled;
  final int reminderMinutes;
  final bool manualEntriesEnabled;
  final List<WaterIntakeEntry> waterEntries;

  List<WaterIntakeEntry> entriesFor(DateTime day) => List.unmodifiable(
        waterEntries.where((entry) => sameHealthDay(entry.recordedAt, day)),
      );
  int waterMlFor(DateTime day) =>
      entriesFor(day).fold(0, (sum, entry) => sum + entry.amountMl);

  LocalHealthState copyWith({
    int? stepsGoal,
    int? caloriesGoal,
    double? waterGoal,
    bool? remindersEnabled,
    int? reminderMinutes,
    bool? manualEntriesEnabled,
    List<WaterIntakeEntry>? waterEntries,
  }) =>
      LocalHealthState(
        stepsGoal: stepsGoal ?? this.stepsGoal,
        caloriesGoal: caloriesGoal ?? this.caloriesGoal,
        waterGoal: waterGoal ?? this.waterGoal,
        remindersEnabled: remindersEnabled ?? this.remindersEnabled,
        reminderMinutes: reminderMinutes ?? this.reminderMinutes,
        manualEntriesEnabled: manualEntriesEnabled ?? this.manualEntriesEnabled,
        waterEntries: waterEntries ?? this.waterEntries,
      );

  Map<String, Object> toJson() => {
        'version': 1,
        'stepsGoal': stepsGoal,
        'caloriesGoal': caloriesGoal,
        'waterGoal': waterGoal,
        'remindersEnabled': remindersEnabled,
        'reminderMinutes': reminderMinutes,
        'manualEntriesEnabled': manualEntriesEnabled,
        'waterEntries': waterEntries.map((entry) => entry.toJson()).toList(),
      };

  factory LocalHealthState.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1 ||
        json['remindersEnabled'] is! bool ||
        json['manualEntriesEnabled'] is! bool ||
        json['waterEntries'] is! List) {
      throw const FormatException('Invalid local health schema');
    }
    final waterGoal = json['waterGoal'];
    if (waterGoal is! num || !waterGoal.isFinite || waterGoal <= 0) {
      throw const FormatException('Invalid water goal');
    }
    final entries = <WaterIntakeEntry>[];
    final totalsByDay = <String, int>{};
    for (final item in json['waterEntries'] as List) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid water entry');
      }
      final entry = WaterIntakeEntry.fromJson(item);
      final day = entry.recordedAt;
      final key = '${day.year}-${day.month}-${day.day}';
      final total = (totalsByDay[key] ?? 0) + entry.amountMl;
      if (total > maxExactHealthInteger) {
        throw const FormatException('Invalid water total');
      }
      totalsByDay[key] = total;
      entries.add(entry);
    }
    // Keep the timeline newest-first, including older app/imported data.
    entries.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return LocalHealthState(
      stepsGoal: _positiveInteger(json['stepsGoal']),
      caloriesGoal: _positiveInteger(json['caloriesGoal']),
      waterGoal: waterGoal.toDouble(),
      remindersEnabled: json['remindersEnabled'] as bool,
      reminderMinutes: _positiveInteger(json['reminderMinutes']),
      manualEntriesEnabled: json['manualEntriesEnabled'] as bool,
      waterEntries: entries,
    );
  }
}

int _positiveInteger(Object? value) {
  if (value is! num ||
      !value.isFinite ||
      value <= 0 ||
      value > maxExactHealthInteger ||
      value != value.roundToDouble()) {
    throw const FormatException('Invalid positive integer');
  }
  return value.toInt();
}
