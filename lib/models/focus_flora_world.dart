import 'focus_flora_models.dart';

const _assetRoot = 'assets/placeholders/';

List<FocusCountry> createFocusFloraWorld() => [
      _country('france', 'France', 'Europe', [
        _plant('lavender', assetFileName: 'lavender.png'),
        _plant('iris', assetFileName: 'iris.png'),
        _plant('poppy', assetFileName: 'poppy.png'),
        _plant('rosemary', assetFileName: 'rosemary.png'),
      ]),
      _country('italy', 'Italy', 'Europe', [
        _plant('olive', assetFileName: 'olives.png'),
        _plant('lemon-tree'),
        _plant('cypress'),
        _plant('bougainvillea'),
      ]),
      _country('netherlands', 'Netherlands', 'Europe', [
        _plant('tulip', assetFileName: 'tulip.png'),
        _plant('hyacinth', assetFileName: 'hyacinth.png'),
        _plant('daffodil', assetFileName: 'Daffodils.png'),
        _plant('crocus', assetFileName: 'crocus.png'),
      ]),
      _country('switzerland', 'Switzerland', 'Europe', [
        _plant('edelweiss', assetFileName: 'Edelweiss.png'),
        _plant('alpine-gentian', assetFileName: 'Alpine gentian.png'),
        _plant('bellflower', assetFileName: 'Bellflower.png'),
        _plant('alpine-rose', assetFileName: 'alpine rose.png'),
      ]),
      _country('poland', 'Poland', 'Europe', [
        _plant('cornflower', assetFileName: 'cornflower.png'),
        _plant('poppy', assetFileName: 'poppy.png'),
        _plant('linden-sapling', assetFileName: 'Linden sapling.png'),
        _plant('chamomile', assetFileName: 'Chamomile.png'),
      ]),
      _country('spain', 'Spain', 'Europe', [
        _plant('orange-tree', assetFileName: 'orange tree.png'),
        _plant('olive', assetFileName: 'olives.png'),
        _plant('oleander', assetFileName: 'oleander.png'),
        _plant('lavender', assetFileName: 'lavender.png'),
      ]),
      _country(
          'japan',
          'Japan',
          'Asia',
          [
            _plant(
              'cherry-blossom',
              rarity: FocusPlantRarity.uncommon,
              assetFileName: 'Cherry blossom.png',
              accumulatedFocusMinutes: 65,
            ),
            _plant(
              'japanese-maple',
              rarity: FocusPlantRarity.special,
              assetFileName: 'Japanese maple.png',
            ),
            _plant(
              'camellia',
              assetFileName: 'camellia.png',
              discovered: true,
              accumulatedFocusMinutes: 50,
            ),
            _plant(
              'bonsai-pine',
              rarity: FocusPlantRarity.rare,
              assetFileName: 'bonsai pine.png',
              discovered: true,
              accumulatedFocusMinutes: 150,
            ),
          ],
          stampAssetFileName: 'Japan stamp.png'),
      _country('china', 'China', 'Asia', [
        _plant('lotus'),
        _plant('peony'),
        _plant('bamboo'),
        _plant('plum-blossom'),
      ]),
      _country('india', 'India', 'Asia', [
        _plant('jasmine'),
        _plant('lotus'),
        _plant('marigold'),
        _plant('banyan-sapling'),
      ]),
      _country('thailand', 'Thailand', 'Asia', [
        _plant('orchid'),
        _plant('frangipani'),
        _plant('lotus'),
        _plant('banana-plant'),
      ]),
      _country('indonesia', 'Indonesia', 'Asia', [
        _plant('hibiscus'),
        _plant('birds-nest-fern'),
        _plant('coffee-plant'),
        _plant('tropical-orchid'),
      ]),
      _country('south-korea', 'South Korea', 'Asia', [
        _plant('hibiscus-syriacus'),
        _plant('chrysanthemum'),
        _plant('pine'),
        _plant('azalea'),
      ]),
      _country('south-africa', 'South Africa', 'Africa', [
        _plant('protea'),
        _plant('bird-of-paradise'),
        _plant('aloe'),
        _plant('strelitzia'),
      ]),
      _country('morocco', 'Morocco', 'Africa', [
        _plant('argan-tree'),
        _plant('date-palm'),
        _plant('oleander', assetFileName: 'oleander.png'),
        _plant('mint'),
      ]),
      _country('kenya', 'Kenya', 'Africa', [
        _plant('acacia'),
        _plant('aloe'),
        _plant('flame-lily'),
        _plant('coffee-plant'),
      ]),
      _country('madagascar', 'Madagascar', 'Africa', [
        _plant('travellers-palm'),
        _plant('baobab'),
        _plant('vanilla-orchid'),
        _plant('madagascar-periwinkle'),
      ]),
      _country('brazil', 'Brazil', 'South America', [
        _plant('monstera'),
        _plant('bromeliad'),
        _plant('orchid'),
        _plant('brazil-nut-sapling'),
      ]),
      _country('peru', 'Peru', 'South America', [
        _plant('cacao-plant'),
        _plant('quinoa'),
        _plant('cantua'),
        _plant('giant-water-lily'),
      ]),
      _country('colombia', 'Colombia', 'South America', [
        _plant('orchid'),
        _plant('coffee-plant'),
        _plant('heliconia'),
        _plant('wax-palm'),
      ]),
      _country('argentina', 'Argentina', 'South America', [
        _plant('jacaranda'),
        _plant('pampas-grass'),
        _plant('ceibo'),
        _plant('yerba-mate'),
      ]),
      _country('usa', 'USA', 'North America', [
        _plant('saguaro-cactus'),
        _plant('california-poppy'),
        _plant('giant-sequoia-sapling'),
        _plant('bluebonnet'),
      ]),
      _country('canada', 'Canada', 'North America', [
        _plant('maple-sapling'),
        _plant('pine'),
        _plant('fireweed'),
        _plant('labrador-tea'),
      ]),
      _country('mexico', 'Mexico', 'North America', [
        _plant('agave'),
        _plant('dahlia'),
        _plant('prickly-pear-cactus'),
        _plant('marigold'),
      ]),
      _country('australia', 'Australia', 'Oceania', [
        _plant('eucalyptus'),
        _plant('banksia'),
        _plant('bottlebrush'),
        _plant('wattle'),
      ]),
      _country('new-zealand', 'New Zealand', 'Oceania', [
        _plant('silver-fern'),
        _plant('kowhai'),
        _plant('pohutukawa'),
        _plant('cabbage-tree'),
      ]),
      _country('fiji', 'Fiji', 'Oceania', [
        _plant('hibiscus'),
        _plant('frangipani'),
        _plant('coconut-palm'),
        _plant('tropical-fern'),
      ]),
    ];

FocusCountry _country(
  String id,
  String name,
  String continent,
  List<_PlantDefinition> definitions, {
  String? stampAssetFileName,
}) {
  return FocusCountry(
    id: id,
    name: name,
    continent: continent,
    stampAssetPath:
        stampAssetFileName == null ? null : '$_assetRoot$stampAssetFileName',
    plants: List.unmodifiable([
      for (var index = 0; index < definitions.length; index++)
        definitions[index].toPlant(
          countryId: id,
          countryName: name,
          continent: continent,
          index: index,
        ),
    ]),
  );
}

_PlantDefinition _plant(
  String id, {
  FocusPlantRarity? rarity,
  String? assetFileName,
  bool discovered = false,
  int accumulatedFocusMinutes = 0,
}) =>
    _PlantDefinition(
      id: id,
      rarity: rarity,
      assetFileName: assetFileName,
      discovered: discovered,
      accumulatedFocusMinutes: accumulatedFocusMinutes,
    );

class _PlantDefinition {
  const _PlantDefinition({
    required this.id,
    required this.rarity,
    required this.assetFileName,
    required this.discovered,
    required this.accumulatedFocusMinutes,
  });

  final String id;
  final FocusPlantRarity? rarity;
  final String? assetFileName;
  final bool discovered;
  final int accumulatedFocusMinutes;

  FocusPlant toPlant({
    required String countryId,
    required String countryName,
    required String continent,
    required int index,
  }) {
    final resolvedRarity = rarity ?? FocusPlantRarity.values[index];
    return FocusPlant(
      id: '$countryId-$id',
      name: _displayName(id),
      countryId: countryId,
      countryName: countryName,
      continent: continent,
      assetPath: assetFileName == null ? null : '$_assetRoot$assetFileName',
      requiredFocusMinutes: resolvedRarity.requiredFocusMinutes,
      rarity: resolvedRarity,
      discovered: discovered,
      accumulatedFocusMinutes: accumulatedFocusMinutes,
    );
  }
}

String _displayName(String id) => id
    .split('-')
    .map((word) =>
        word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
    .join(' ')
    .replaceAll('Usa', 'USA')
    .replaceAll('Kowhai', 'Kōwhai')
    .replaceAll('Birds Nest', "Bird's nest")
    .replaceAll('Travellers', "Traveller's")
    .replaceAll('Hibiscus Syriacus', 'Hibiscus syriacus');
