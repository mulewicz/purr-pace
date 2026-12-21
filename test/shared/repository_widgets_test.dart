import 'dart:convert';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/models/calendar/calendar_snapshot.dart';
import 'package:health_tracker_ui/providers/calendar/calendar_data_provider.dart';
import 'package:health_tracker_ui/providers/settings/calendar_settings_provider.dart';
import 'package:health_tracker_ui/providers/focus/focus_provider.dart';
import 'package:health_tracker_ui/providers/health/health_provider.dart';
import 'package:health_tracker_ui/providers/account/profile_provider.dart';
import 'package:health_tracker_ui/repositories/account_local_store.dart';
import 'package:health_tracker_ui/repositories/calendar_repository.dart';
import 'package:health_tracker_ui/screens/calendar/calendar_screen.dart';
import 'package:health_tracker_ui/screens/focus/focus_screens.dart';
import 'package:health_tracker_ui/widgets/home/add_to_today_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Store extends AccountLocalStore {
  _Store() : super(userId: 'widget-domain');
  bool failRead = false, failWrite = false;
  Completer<void>? gate;
  @override
  Future<String?> readString(String name) => failRead
      ? Future<String?>.error(StateError('Read failed'))
      : super.readString(name);
  @override
  Future<void> writeStrings(Map<String, String> values) async {
    if (failWrite) throw StateError('Write failed');
    if (gate != null) await gate!.future;
    await super.writeStrings(values);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('focus retry restores data and clears the visible read error',
      (tester) async {
    final store = _Store()..failRead = true;
    final focus = FocusProvider(store: store);
    addTearDown(focus.dispose);
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: focus, child: const MaterialApp(home: FocusMinimalScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    store.failRead = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsNothing);
    expect(focus.storageError, isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('calendar reload button recovers a failed read', (tester) async {
    final store = _Store();
    SharedPreferences.setMockInitialValues({
      store.key(CalendarRepository.storageKey): jsonEncode(
          CalendarSnapshot(cycleStart: DateTime(2026, 10, 1)).toJson())
    });
    store.failRead = true;
    final data = CalendarDataProvider(store: store);
    addTearDown(data.dispose);
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: data),
      ChangeNotifierProvider(create: (_) => CalendarSettingsProvider()),
      ChangeNotifierProvider(create: (_) => ProfileProvider()),
      ChangeNotifierProvider(create: (_) => HealthProvider()),
    ], child: const MaterialApp(home: CalendarScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    store.failRead = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsNothing);
    expect(data.cycleStart, DateTime(2026, 10, 1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('failed quick workout keeps the form open and retry saves once',
      (tester) async {
    final store = _Store()..failWrite = true;
    final data = CalendarDataProvider(store: store);
    addTearDown(data.dispose);
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: data,
        child: MaterialApp(
            home: Builder(
                builder: (context) => Scaffold(
                        body: TextButton(
                      onPressed: () => showAddToTodaySheet(context),
                      child: const Text('Open sheet'),
                    ))))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Workout'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save workout'));
    await tester.tap(find.text('Save workout'));
    await tester.pumpAndSettle();
    expect(find.text('Save workout'), findsOneWidget);
    expect(data.workoutsFor(DateTime.now()), isEmpty);
    expect(tester.takeException(), isNull);
    store.failWrite = false;
    await tester.tap(find.text('Save workout'));
    await tester.pumpAndSettle();
    expect(find.text('Save workout'), findsNothing);
    expect(data.workoutsFor(DateTime.now()), hasLength(1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('double tapping a pending quick workout saves one record',
      (tester) async {
    final store = _Store()..gate = Completer<void>();
    final data = CalendarDataProvider(store: store);
    addTearDown(data.dispose);
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: data,
        child: MaterialApp(
            home: Builder(
                builder: (context) => Scaffold(
                        body: TextButton(
                      onPressed: () => showAddToTodaySheet(context),
                      child: const Text('Open sheet'),
                    ))))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Workout'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save workout'));
    await tester.tap(find.text('Save workout'));
    await tester.pump();
    await tester.tap(find.text('Save workout'));
    await tester.pump();
    expect(data.workoutsFor(DateTime.now()), isEmpty);
    store.gate!.complete();
    await tester.pumpAndSettle();
    expect(data.workoutsFor(DateTime.now()), hasLength(1));
    expect(find.text('Save workout'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
