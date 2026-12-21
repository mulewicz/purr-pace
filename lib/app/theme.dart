import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const ink = Color(0xFF111116);
  static const inkSoft = Color(0xFF35353B);
  static const paper = Color(0xFFFBFBFA);
  static const card = Color(0xFFFFFFFF);
  static const line = Color(0xFFEAEAEA);
  static const muted = Color(0xFF8D8D93);
  static const blueBackground = Color(0xFFDCEBFA);
  static const pinkBackground = Color(0xFFFBE2E4);
  static const peachBackground = Color(0xFFFFE7D4);
  static const cyan = Color(0xFF4FD6F2);
  static const blue = Color(0xFF5B91D8);
  static const purple = Color(0xFF9A7EEA);
  static const pink = Color(0xFFF08C91);
  static const red = Color(0xFFEA6E75);
  static const deepRed = Color(0xFFBB4352);
  static const green = Color(0xFF48D59B);
  static const yellow = Color(0xFFFFB63F);
}

extension AppThemeColors on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  Color get appBackground => Theme.of(this).scaffoldBackgroundColor;

  Color get appCard => isDarkMode ? const Color(0xFF202027) : AppColors.card;

  Color get appElevatedCard =>
      isDarkMode ? const Color(0xFF292930) : AppColors.card;

  Color get appText => isDarkMode ? Colors.white : AppColors.ink;

  Color get appMutedText => isDarkMode ? Colors.white60 : AppColors.muted;

  Color get appLine => isDarkMode ? Colors.white12 : AppColors.line;

  Color get appField => isDarkMode ? const Color(0xFF25252C) : AppColors.card;
}

ThemeData buildAppTheme({Brightness brightness = Brightness.light}) {
  final isDark = brightness == Brightness.dark;
  final surface = isDark ? const Color(0xFF111116) : AppColors.paper;
  final card = isDark ? const Color(0xFF202027) : Colors.white;
  final line = isDark ? Colors.white12 : AppColors.line;
  final foreground = isDark ? Colors.white : AppColors.ink;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: surface,
    colorScheme: ColorScheme.fromSeed(
      seedColor: isDark ? AppColors.yellow : AppColors.ink,
      brightness: brightness,
      surface: surface,
    ),
    dividerColor: line,
    cardColor: card,
    dialogTheme: DialogThemeData(backgroundColor: card),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: card),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? (isDark ? AppColors.ink : Colors.white)
            : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.green
            : (isDark ? Colors.white24 : null),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: isDark ? AppColors.yellow : AppColors.ink,
      contentTextStyle: TextStyle(color: isDark ? AppColors.ink : Colors.white),
    ),
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        fontSize: 42,
        height: 1.05,
        fontWeight: FontWeight.w500,
        letterSpacing: -1.8,
      ),
      headlineMedium: TextStyle(
        fontSize: 30,
        height: 1.1,
        fontWeight: FontWeight.w500,
        letterSpacing: -1.1,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        height: 1.15,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.7,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.35,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.35),
      bodyMedium: TextStyle(fontSize: 14, height: 1.35),
      bodySmall: TextStyle(fontSize: 12, height: 1.3),
    ).apply(bodyColor: foreground, displayColor: foreground),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.yellow, width: 2),
      ),
    ),
  );
}
