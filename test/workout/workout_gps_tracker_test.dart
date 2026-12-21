import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:health_tracker_ui/services/workout/workout_gps_tracker.dart';

void main() {
  test('tracks kilometre splits and excludes jumps after a segment reset', () {
    final tracker = WorkoutGpsTracker();
    final start = DateTime.utc(2026, 12, 4);

    bool record(int seconds, double longitude, {double accuracy = 5}) {
      final time = start.add(Duration(seconds: seconds));
      return tracker.addPosition(
        Position(
          longitude: longitude,
          latitude: 0,
          timestamp: time,
          accuracy: accuracy,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        ),
        now: time,
        seconds: seconds.toDouble(),
      );
    }

    expect(record(0, 0), isTrue);
    expect(record(30, .0054), isTrue);
    expect(record(60, .0108), isTrue);
    expect(tracker.meters, closeTo(1201, 2));
    expect(tracker.splits, [50]);
    expect(tracker.speedAt(60), greaterThan(0));
    expect(tracker.speedAt(69), 0);
    expect(record(65, .02, accuracy: 80), isTrue);
    expect(tracker.status, 'Weak GPS signal');
    expect(record(70, .02), isTrue);
    expect(tracker.route.last.startsSegment, isTrue);
    expect(tracker.meters, closeTo(1201, 2));
  });
}
