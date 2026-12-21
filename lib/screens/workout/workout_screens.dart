import 'dart:async';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_routes.dart';
import '../../models/workout/workout_tracking.dart';
import '../../services/workout/workout_gps_tracker.dart';
import '../../widgets/workout/workout_tracking_details.dart';
import '../../providers/calendar/calendar_data_provider.dart';
import '../../providers/settings/calendar_settings_provider.dart';
import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/shared/session_summary_style.dart';

part 'workout_summary_card.dart';
part 'workout_start_screen.dart';
part 'workout_active_screen.dart';
part 'workout_complete_screen.dart';

enum _Sport {
  running('Running', Icons.directions_run_rounded),
  cycling('Cycling', Icons.directions_bike_outlined),
  walking('Walking', Icons.directions_walk_rounded),
  gym('Gym', Icons.fitness_center_rounded);

  const _Sport(this.label, this.icon);
  final String label;
  final IconData icon;
  bool get outdoors => this != gym;
}

class _WorkoutPlan {
  const _WorkoutPlan(this.sport, {this.minutes, this.km, this.position});
  final _Sport sport;
  final int? minutes;
  final double? km;
  final Position? position;
}

class _WorkoutCat extends StatelessWidget {
  const _WorkoutCat(this.pose, {required this.size});
  final String pose;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
        pose == _Sport.walking.name
            ? 'assets/cat_steps.png'
            : 'assets/workout_cat_$pose.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      );
}
