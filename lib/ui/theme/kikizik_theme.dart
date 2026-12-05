import 'package:material_ui/material_ui.dart';

class KikiZikColors {
  // Sober Dark Palette (inspired by KikiZik without excess decoration)
  static const darkBg = Color(0xFF141916);
  static const darkSurface = Color(0xFF1C221E);
  static const darkSurfaceElevated = Color(0xFF29312B);
  static const darkBorder = Color(0xFF39443C);
  static const darkTextPrimary = Color(0xFFF4F4EB);
  static const darkTextSecondary = Color(0xFFBAC5BB);
  static const darkAccent = Color(0xFF9AD9AA);

  // Sober Light Palette
  static const lightBg = Color(0xFFF7F6EF);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceElevated = Color(0xFFEAECE3);
  static const lightBorder = Color(0xFFD0D7CC);
  static const lightTextPrimary = Color(0xFF19251C);
  static const lightTextSecondary = Color(0xFF505F54);
  static const lightAccent = Color(0xFF26633D);
}

class KikiZikTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      surface: KikiZikColors.darkBg,
      surfaceContainer: KikiZikColors.darkSurface,
      surfaceContainerHigh: KikiZikColors.darkSurfaceElevated,
      primary: KikiZikColors.darkAccent,
      primaryContainer: KikiZikColors.darkSurfaceElevated,
      onPrimaryContainer: KikiZikColors.darkTextPrimary,
      secondaryContainer: KikiZikColors.darkAccent,
      onSecondaryContainer: Color(0xFF102918),
      onPrimary: Color(0xFF102918),
      secondary: KikiZikColors.darkAccent,
      onSurface: KikiZikColors.darkTextPrimary,
      onSurfaceVariant: KikiZikColors.darkTextSecondary,
      outline: KikiZikColors.darkBorder,
      outlineVariant: KikiZikColors.darkBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: KikiZikColors.darkBg,
      dividerColor: KikiZikColors.darkBorder,
      cardColor: KikiZikColors.darkSurface,
      appBarTheme: const AppBarTheme(
        backgroundColor: KikiZikColors.darkBg,
        foregroundColor: KikiZikColors.darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KikiZikColors.darkSurfaceElevated,
        hintStyle: const TextStyle(color: KikiZikColors.darkTextSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: KikiZikColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: KikiZikColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: KikiZikColors.darkAccent,
            width: 1.4,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
        activeTrackColor: KikiZikColors.darkAccent,
        inactiveTrackColor: KikiZikColors.darkBorder,
        thumbColor: KikiZikColors.darkTextPrimary,
      ),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      surface: KikiZikColors.lightBg,
      surfaceContainer: KikiZikColors.lightSurface,
      surfaceContainerHigh: KikiZikColors.lightSurfaceElevated,
      primary: KikiZikColors.lightAccent,
      primaryContainer: KikiZikColors.lightSurfaceElevated,
      onPrimaryContainer: KikiZikColors.lightTextPrimary,
      secondaryContainer: KikiZikColors.lightAccent,
      onSecondaryContainer: Colors.white,
      onPrimary: Colors.white,
      secondary: KikiZikColors.lightAccent,
      onSurface: KikiZikColors.lightTextPrimary,
      onSurfaceVariant: KikiZikColors.lightTextSecondary,
      outline: KikiZikColors.lightBorder,
      outlineVariant: KikiZikColors.lightBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: KikiZikColors.lightBg,
      dividerColor: KikiZikColors.lightBorder,
      cardColor: KikiZikColors.lightSurface,
      appBarTheme: const AppBarTheme(
        backgroundColor: KikiZikColors.lightBg,
        foregroundColor: KikiZikColors.lightTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KikiZikColors.lightSurface,
        hintStyle: const TextStyle(color: KikiZikColors.lightTextSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: KikiZikColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: KikiZikColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: KikiZikColors.lightAccent,
            width: 1.4,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 3,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
        activeTrackColor: KikiZikColors.lightAccent,
        inactiveTrackColor: KikiZikColors.lightBorder,
        thumbColor: KikiZikColors.lightAccent,
      ),
    );
  }
}
