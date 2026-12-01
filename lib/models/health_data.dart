class HealthData {
  final int heartRate;
  final int steps;
  final int calories;
  final double temperature;
  final double water;

  final int stepsGoal;
  final int caloriesGoal;
  final double waterGoal;

  final double distanceKm;
  final int activeMinutes;
  final int floors;

  final int streakDays;
  final int activeDaysThisWeek;

  const HealthData({
    required this.heartRate,
    required this.steps,
    required this.calories,
    required this.temperature,
    required this.water,
    required this.stepsGoal,
    required this.caloriesGoal,
    required this.waterGoal,
    required this.distanceKm,
    required this.activeMinutes,
    required this.floors,
    required this.streakDays,
    required this.activeDaysThisWeek,
  });

  HealthData copyWith({
    int? heartRate,
    int? steps,
    int? calories,
    double? temperature,
    double? water,
    int? stepsGoal,
    int? caloriesGoal,
    double? waterGoal,
    double? distanceKm,
    int? activeMinutes,
    int? floors,
    int? streakDays,
    int? activeDaysThisWeek,
  }) {
    return HealthData(
      heartRate: heartRate ?? this.heartRate,
      steps: steps ?? this.steps,
      calories: calories ?? this.calories,
      temperature: temperature ?? this.temperature,
      water: water ?? this.water,
      stepsGoal: stepsGoal ?? this.stepsGoal,
      caloriesGoal: caloriesGoal ?? this.caloriesGoal,
      waterGoal: waterGoal ?? this.waterGoal,
      distanceKm: distanceKm ?? this.distanceKm,
      activeMinutes: activeMinutes ?? this.activeMinutes,
      floors: floors ?? this.floors,
      streakDays: streakDays ?? this.streakDays,
      activeDaysThisWeek: activeDaysThisWeek ?? this.activeDaysThisWeek,
    );
  }
}
