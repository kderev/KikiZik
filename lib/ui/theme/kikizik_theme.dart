import 'package:material_ui/material_ui.dart';

class KikiZikColors {
  // Sober Dark Palette (inspired by KikiZik without excess decoration)
  static const darkBg = Color(0xFF0E0E11);
  static const darkSurface = Color(0xFF15151A);
  static const darkSurfaceElevated = Color(0xFF1E1E25);
  static const darkBorder = Color(0xFF282832);
  static const darkTextPrimary = Color(0xFFF3F3F7);
  static const darkTextSecondary = Color(0xFF9696A5);
  static const darkAccent = Color(0xFFB49CFF);

  // Sober Light Palette
  static const lightBg = Color(0xFFF7F7FA);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceElevated = Color(0xFFEEEEF4);
  static const lightBorder = Color(0xFFE0E0E8);
  static const lightTextPrimary = Color(0xFF14141A);
  static const lightTextSecondary = Color(0xFF5E5E6E);
  static const lightAccent = Color(0xFF6B4EFF);
}

class KikiZikTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      surface: KikiZikColors.darkBg,
      surfaceContainer: KikiZikColors.darkSurface,
      surfaceContainerHigh: KikiZikColors.darkSurfaceElevated,
      primary: KikiZikColors.darkAccent,
      onPrimary: Color(0xFF140D26),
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
          borderSide: const BorderSide(color: KikiZikColors.darkAccent, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
          borderSide: const BorderSide(color: KikiZikColors.lightAccent, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
