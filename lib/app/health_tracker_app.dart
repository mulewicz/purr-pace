import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/calendar/calendar_data_provider.dart';
import '../providers/focus/focus_provider.dart';
import '../providers/health/health_provider.dart';
import '../providers/notifications/notification_inbox.dart';
import '../providers/settings/app_settings_provider.dart';
import '../repositories/account_local_store.dart';
import '../screens/account/app_gateway.dart';
import '../screens/account/onboarding_wizard_screen.dart';
import '../screens/account/settings_screen.dart';
import '../screens/calendar/calendar_screen.dart';
import '../screens/focus/focus_screens.dart';
import '../screens/home/home_screens.dart';
import '../screens/metrics/detail_screens.dart';
import '../screens/metrics/health_carousel_screen.dart';
import '../screens/sleep/sleep_detail_screen.dart';
import '../screens/workout/workout_screens.dart';
import 'app_routes.dart';
import 'theme.dart';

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
        AppRoutes.focusFlora: (_) => const FocusMinimalScreen(),
        AppRoutes.focusSession: (_) => const FocusSessionScreen(),
      },
    );
  }
}
