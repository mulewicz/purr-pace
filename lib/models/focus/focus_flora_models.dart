enum FocusPlantRarity {
  common,
  uncommon,
  rare,
  special,
}

class FocusArea {
  const FocusArea({required this.id, required this.label, required this.icon});

  final String id;
  final String label;
  final String icon;
}

extension FocusPlantRarityRequirements on FocusPlantRarity {
  int get requiredFocusMinutes {
    switch (this) {
      case FocusPlantRarity.common:
        return 50;
      case FocusPlantRarity.uncommon:
        return 100;
      case FocusPlantRarity.rare:
        return 150;
      case FocusPlantRarity.special:
        return 250;
    }
  }
}

class FocusPlant {
  const FocusPlant({
    required this.id,
    required this.name,
    required this.countryId,
    required this.countryName,
    required this.continent,
    required this.requiredFocusMinutes,
    required this.rarity,
    this.assetPath,
    this.discovered = false,
    this.accumulatedFocusMinutes = 0,
  });

  final String id;
  final String name;
  final String countryId;
  final String countryName;
  final String continent;
  final String? assetPath;
  final int requiredFocusMinutes;
  final FocusPlantRarity rarity;
  final bool discovered;
  final int accumulatedFocusMinutes;

  bool get hasAsset => assetPath != null;
  double get progress =>
      (accumulatedFocusMinutes / requiredFocusMinutes).clamp(0.0, 1.0);
  bool get isComplete =>
      discovered || accumulatedFocusMinutes >= requiredFocusMinutes;
  int get minutesRemaining => (requiredFocusMinutes - accumulatedFocusMinutes)
      .clamp(0, requiredFocusMinutes);

  FocusPlant copyWith({
    bool? discovered,
    int? accumulatedFocusMinutes,
  }) {
    return FocusPlant(
      id: id,
      name: name,
      countryId: countryId,
      countryName: countryName,
      continent: continent,
      assetPath: assetPath,
      requiredFocusMinutes: requiredFocusMinutes,
      rarity: rarity,
      discovered: discovered ?? this.discovered,
      accumulatedFocusMinutes:
          accumulatedFocusMinutes ?? this.accumulatedFocusMinutes,
    );
  }
}

class FocusCountry {
  FocusCountry({
    required this.id,
    required this.name,
    required this.continent,
    required List<FocusPlant> plants,
    this.stampAssetPath,
  })  : assert(
            plants.length == 4, 'Every Focus Flora country has four plants.'),
        plants = List.unmodifiable(plants);

  final String id;
  final String name;
  final String continent;
  final List<FocusPlant> plants;
  final String? stampAssetPath;

  int get discoveredCount => plants.where((plant) => plant.discovered).length;
  int get totalPlants => plants.length;
  double get progress => discoveredCount / totalPlants;
  bool get isCompleted => discoveredCount == totalPlants;

  FocusCountry copyWith({List<FocusPlant>? plants}) => FocusCountry(
        id: id,
        name: name,
        continent: continent,
        plants: plants ?? this.plants,
        stampAssetPath: stampAssetPath,
      );
}

class FocusSession {
  const FocusSession({
    required this.id,
    required this.startedAt,
    required this.durationMinutes,
    required this.completed,
    required this.plantId,
    required this.countryId,
    this.focusAreaId = 'work',
  });

  final String id;
  final DateTime startedAt;
  final int durationMinutes;
  final bool completed;
  final String plantId;
  final String countryId;
  final String focusAreaId;
}
