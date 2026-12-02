import 'session/account_data_scope.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/app_settings_provider.dart';

import 'providers/calendar_data_provider.dart';
import 'providers/focus_provider.dart';
import 'providers/health_provider.dart';
import 'providers/notification_inbox.dart';
import 'repositories/account_local_store.dart';

import 'screens/detail_screens.dart';
import 'screens/home_screens.dart';
import 'screens/workout_screens.dart';
import 'theme.dart';
import 'firebase_web_options.dart';
import 'screens/settings_screen.dart';
import 'screens/health_carousel_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/onboarding_wizard_screen.dart';
import 'screens/sleep_detail_screen.dart';
import 'screens/focus_screens.dart';
import 'screens/app_gateway.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: kIsWeb ? firebaseWebOptions : null);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const AccountDataScope(child: HealthTrackerApp()),
    ),
  );
}

abstract final class AppRoutes {
  static const welcome = '/';
  static const onboarding = '/onboarding';
  static const home = '/home';
  static const profile = '/profile';
  static const steps = '/steps';
  static const calories = '/calories';
  static const temperature = '/temperature';
  static const water = '/water';
  static const sleep = '/sleep';
  static const workoutStart = '/workout-start';
  static const workoutActive = '/workout-active';
  static const workoutComplete = '/workout-complete';
  static const settings = '/settings';
  static const healthMetrics = '/health-metrics';
  static const calendar = '/calendar';
  static const focusFlora = '/focus-flora';
  static const focusSession = '/focus-session';
}

class HealthTrackerApp extends StatelessWidget {
  const HealthTrackerApp({super.key, this.onExitVisualisation});

  final VoidCallback? onExitVisualisation;

  @override
  Widget build(BuildContext context) {
    final exit = onExitVisualisation;
    final appSettings = context.watch<AppSettingsProvider>();

    return MaterialApp(
      title: 'Purr & Pace',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      darkTheme: buildAppTheme(brightness: Brightness.dark),
      themeMode: appSettings.themeMode,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return ChangeNotifierProvider(
          create: (context) => NotificationInbox(
            store: context.read<AccountLocalStore>(),
            settings: context.read<AppSettingsProvider>(),
            health: context.read<HealthProvider>(),
            focus: context.read<FocusProvider>(),
            calendar: context.read<CalendarDataProvider>(),
            visualisation: exit != null,
          ),
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
              systemNavigationBarColor:
                  isDark ? const Color(0xFF111116) : Colors.white,
              systemNavigationBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
            ),
            child: exit == null
                ? child ?? const SizedBox.shrink()
                : Column(
                    children: [
                      Material(
                        child: SafeArea(
                          bottom: false,
                          child: ListTile(
                            dense: true,
                            title: const Text('Visualisation · Sample data'),
                            trailing: TextButton(
                              onPressed: exit,
                              child: const Text('Exit'),
                            ),
                          ),
                        ),
                      ),
                      Expanded(child: child ?? const SizedBox.shrink()),
                    ],
                  ),
          ),
        );
      },
      initialRoute: AppRoutes.welcome,
      routes: {
        AppRoutes.welcome: (_) =>
            exit == null ? const AppGateway() : const HomeScreen(),
        AppRoutes.onboarding: (_) => const OnboardingWizardScreen(),
        AppRoutes.home: (_) =>
            exit == null ? const AppGateway() : const HomeScreen(),
        AppRoutes.profile: (_) => const ProfileScreen(),
        AppRoutes.steps: (_) => const StepsDetailScreen(),
        AppRoutes.calories: (_) => const CaloriesDetailScreen(),
        AppRoutes.temperature: (_) => const TemperatureDetailScreen(),
        AppRoutes.water: (_) => const WaterDetailScreen(),
        AppRoutes.sleep: (_) => const SleepDetailScreen(),
        AppRoutes.workoutStart: (_) => const WorkoutStartScreen(),
        AppRoutes.workoutActive: (_) => const WorkoutActiveScreen(),
        AppRoutes.workoutComplete: (_) => const WorkoutCompleteScreen(),
        AppRoutes.settings: (_) => SettingsScreen(visualisation: exit != null),
        AppRoutes.healthMetrics: (_) => const HealthCarouselScreen(),
        AppRoutes.calendar: (_) => const CalendarScreen(),
        AppRoutes.focusFlora: (_) => const FocusFloraJourneyScreen(),
        AppRoutes.focusSession: (_) => const FocusSessionScreen(),
      },
    );
  }
}
