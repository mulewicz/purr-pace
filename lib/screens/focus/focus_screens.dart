import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/app_routes.dart';
import '../../providers/focus/focus_provider.dart';
import '../../providers/settings/app_settings_provider.dart';
import '../../services/focus/focus_alerts.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/shared/session_summary_style.dart';
import '../../widgets/shared/storage_retry_notice.dart';

part 'focus_badges_screen.dart';
part 'focus_session_screen.dart';
part 'focus_summary_card.dart';
