import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/health/health_provider.dart';
import 'package:health_tracker_ui/repositories/account_local_store.dart';
import 'package:health_tracker_ui/repositories/local_health_repository.dart';
import 'package:health_tracker_ui/session/health_day_boundary.dart';
import 'package:health_tracker_ui/widgets/health/health_storage_status.dart';
import 'package:health_tracker_ui/widgets/health/health_targets_sheet.dart';
import 'package:health_tracker_ui/widgets/metrics/water_amount_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingWriteStore extends AccountLocalStore {
  _FailingWriteStore() : super(userId: 'widget');
  bool fail = true;
  @override
  Future<void> writeString(String name, String value) => fail
      ? Future<void>.error(StateError('Disk unavailable'))
      : super.writeString(name, value);
  @override
  Future<void> writeStrings(Map<String, String> values) => fail
      ? Future<void>.error(StateError('Write failed'))
      : super.writeStrings(values);
}

Widget _app(HealthProvider health, {bool boundary = false}) {
  final app = MaterialApp(
      home: Builder(
          builder: (context) => Scaffold(
                  body: Column(children: [
                const HealthStorageStatus(),
                Text('Water: ${context.watch<HealthProvider>().data.water}'),
                TextButton(
                    onPressed: () => showHealthTargetsSheet(context),
                    child: const Text('Open targets')),
              ]))));
  return ChangeNotifierProvider.value(
      value: health, child: boundary ? HealthDayBoundary(child: app) : app);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('midnight timer refreshes the visible day without losing history',
      (tester) async {
    var now = DateTime(2026, 10, 31, 23, 59, 59);
    final health = HealthProvider(now: () => now);
    addTearDown(health.dispose);
    await tester.pumpWidget(_app(health, boundary: true));
    await tester.pumpAndSettle();
    health.addWater(.5);
    await tester.pumpAndSettle();
    expect(find.text('Water: 0.5'), findsOneWidget);
    now = DateTime(2026, 11, 1, 0, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Water: 0.0'), findsOneWidget);
    expect(health.allWaterHistory, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'returning from background refreshes date and releases timer on dispose',
      (tester) async {
    var now = DateTime(2026, 10, 31, 12);
    final health = HealthProvider(now: () => now);
    addTearDown(health.dispose);
    await tester.pumpWidget(_app(health, boundary: true));
    await tester.pumpAndSettle();
    health.addWater(.25);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = DateTime(2026, 11, 1, 12);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Water: 0.0'), findsOneWidget);
    expect(health.allWaterHistory, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('daily targets validate and persist one complete update',
      (tester) async {
    final store = AccountLocalStore(userId: 'targets');
    final health = HealthProvider(store: store);
    addTearDown(health.dispose);
    await tester.pumpWidget(_app(health));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open targets'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(3));
    await tester.enterText(fields.at(0), '0');
    await tester.enterText(fields.at(2), 'NaN');
    await tester.tap(find.text('Save targets'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a positive whole number'), findsOneWidget);
    expect(find.text('Enter a positive amount'), findsOneWidget);
    expect(health.data.stepsGoal, 10000);
    await tester.enterText(fields.at(0), '8000');
    await tester.enterText(fields.at(1), '600');
    await tester.enterText(fields.at(2), '2,5');
    await tester.tap(find.text('Save targets'));
    await tester.pumpAndSettle();
    expect(find.text('Save targets'), findsNothing);
    final saved = (await LocalHealthRepository(store: store).load()).state;
    expect(saved.stepsGoal, 8000);
    expect(saved.caloriesGoal, 600);
    expect(saved.waterGoal, 2.5);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('write error is visible and retry preserves water',
      (tester) async {
    final store = _FailingWriteStore();
    final health = HealthProvider(store: store);
    addTearDown(health.dispose);
    await tester.pumpWidget(_app(health));
    await tester.pumpAndSettle();
    health.addWater(.25);
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Water: 0.25'), findsOneWidget);
    store.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsNothing);
    expect(health.storageError, isNull);
    expect(
        (await LocalHealthRepository(store: store).load())
            .state
            .waterEntries
            .single
            .amountMl,
        250);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('failed target save keeps dialog open until retry succeeds',
      (tester) async {
    final store = _FailingWriteStore();
    final health = HealthProvider(store: store);
    addTearDown(health.dispose);
    await tester.pumpWidget(_app(health));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open targets'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '9000');
    await tester.tap(find.text('Save targets'));
    await tester.pumpAndSettle();
    expect(find.text('Save targets'), findsOneWidget);
    expect(find.textContaining('Could not save your targets'), findsOneWidget);
    store.fail = false;
    await tester.tap(find.text('Save targets'));
    await tester.pumpAndSettle();
    expect(find.text('Save targets'), findsNothing);
    expect((await LocalHealthRepository(store: store).load()).state.stepsGoal,
        9000);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('targets form fits a small screen and remains scrollable',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final health = HealthProvider();
    addTearDown(health.dispose);
    await tester.pumpWidget(_app(health));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open targets'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save targets'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Save targets'));
    await tester.pumpAndSettle();
    expect(find.text('Save targets'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
      'custom water input rejects NaN, infinity and invalid millilitres',
      (tester) async {
    int? chosen;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                    body: TextButton(
                  onPressed: () async {
                    chosen = await showWaterAmountDialog(context);
                  },
                  child: const Text('Water input'),
                )))));
    await tester.tap(find.text('Water input'));
    await tester.pumpAndSettle();
    for (final raw in [
      'NaN',
      'Infinity',
      '-250',
      '0',
      '0.001',
      '99999999999999999'
    ]) {
      await tester.enterText(find.byType(TextFormField), raw);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a positive whole amount in ml'), findsOneWidget);
      expect(chosen, isNull);
      expect(tester.takeException(), isNull);
    }
    await tester.enterText(find.byType(TextFormField), '250');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(chosen, 250);
    expect(find.byType(TextFormField), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
