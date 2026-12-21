import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

import '../../models/workout/workout_tracking.dart';

const workoutGpsSettings = LocationSettings(accuracy: LocationAccuracy.best);

Future<void> allowWorkoutLocation() async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw StateError('Location access unavailable');
  }
}

class WorkoutGpsTracker {
  final _route = <WorkoutPoint>[];
  final _splits = <int>[];
  Position? _previous;
  double _previousSeconds = 0;
  double _meters = 0;
  double _speed = 0;
  String _status = 'Looking for GPS…';

  Iterable<WorkoutPoint> get route => _route;
  Iterable<int> get splits => _splits;
  int get splitCount => _splits.length;
  int get lastSplit => _splits.last;
  double get meters => _meters;
  String get status => _status;

  double speedAt(num seconds) => seconds - _previousSeconds > 8 ? 0 : _speed;

  void resetSegment({bool clearSpeed = true}) {
    _previous = null;
    if (clearSpeed) _speed = 0;
  }

  void markUnavailable() {
    resetSegment();
    _status = 'GPS unavailable';
  }

  bool addPosition(Position point,
      {required DateTime now, required double seconds}) {
    if (!point.accuracy.isFinite ||
        point.accuracy > 40 ||
        !point.latitude.isFinite ||
        !point.longitude.isFinite) {
      _status = 'Weak GPS signal';
      resetSegment();
      return true;
    }
    if (now.difference(point.timestamp) > const Duration(seconds: 15)) {
      return false;
    }
    final previous = _previous;
    final segmentSeconds = previous == null
        ? 0.0
        : point.timestamp.difference(previous.timestamp).inMilliseconds / 1000;
    if (previous != null && segmentSeconds <= 0) return false;
    final startsSegment = previous == null || segmentSeconds > 45;
    final distance = startsSegment
        ? 0.0
        : Geolocator.distanceBetween(
            previous.latitude,
            previous.longitude,
            point.latitude,
            point.longitude,
          );
    final threshold = math.max(3, point.accuracy * .25);
    if (!startsSegment &&
        (distance < threshold || distance / segmentSeconds > 40)) {
      if (_status != 'GPS ready' || seconds - _previousSeconds > 8) {
        _status = 'GPS ready';
        _speed = 0;
        return true;
      }
      return false;
    }
    _status = 'GPS ready';
    final nextMeters = _meters + distance;
    while (nextMeters >= (_splits.length + 1) * 1000) {
      final splitAt = (_splits.length + 1) * 1000;
      final fraction = (splitAt - _meters) / distance;
      final splitTime =
          _previousSeconds + (seconds - _previousSeconds) * fraction;
      _splits.add(
          math.max(1, splitTime.round() - _splits.fold(0, (a, b) => a + b)));
    }
    _speed = startsSegment ? 0 : distance / segmentSeconds * 3.6;
    _meters = nextMeters;
    _previous = point;
    _previousSeconds = seconds;
    _route.add((
      lat: point.latitude,
      lng: point.longitude,
      startsSegment: startsSegment
    ));
    return true;
  }
}
