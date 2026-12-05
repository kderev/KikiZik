import 'package:material_ui/material_ui.dart';

/// Palette brute, alignée sur l'identité visuelle de KikiFlix :
/// encre verte presque noire, crème chaud, or patiné et rouille de pellicule.
class KikiZikColors {
  // Encre (mode sombre)
  static const ink = Color(0xFF101211);
  static const inkRaised = Color(0xFF161916);
  static const inkSurface = Color(0xFF1B1E1A);
  static const inkElevated = Color(0xFF242722);
  static const inkHover = Color(0xFF2C2F29);
  static const inkLine = Color(0xFF34362C);
  static const inkLineStrong = Color(0xFF48473C);

  // Crème
  static const cream = Color(0xFFF4F0E6);
  static const creamSoft = Color(0xFFE4E2D9);
  static const faint = Color(0xFFB9B8AE);
  static const faintDim = Color(0xFF8C8B80);

  // Or & accents
  static const gold = Color(0xFFE2B875);
  static const goldBright = Color(0xFFF1CA8C);
  static const goldPale = Color(0xFFEBD6B0);
  static const goldDeep = Color(0xFF75511C);
  static const amber = Color(0xFFE8AA51);
  static const rust = Color(0xFF853622);
  static const sepia = Color(0xFF946E4E);
  static const onGold = Color(0xFF1D1B16);

  // Papier (mode clair)
  static const paper = Color(0xFFF1ECE1);
  static const paperRaised = Color(0xFFF8F5EE);
  static const paperSurface = Color(0xFFFCFAF5);
  static const paperElevated = Color(0xFFE6E0D2);
  static const paperHover = Color(0xFFDDD5C4);
  static const paperLine = Color(0xFFD6CDBA);
  static const paperLineStrong = Color(0xFFBDB39C);
  static const paperInk = Color(0xFF201F1A);
  static const paperInkSoft = Color(0xFF5B574B);
  static const paperGold = Color(0xFF8A5F1F);
}

/// Familles de polices embarquées (voir pubspec.yaml).
class KikiFonts {
  static const display = 'KikiDisplay';
  static const sans = 'KikiSans';
  static const mono = 'KikiMono';
  static const serif = 'KikiSerif';
}

/// Jetons de design spécifiques à KikiZik, accessibles via `context.kiki`.
@immutable
class KikiPalette extends ThemeExtension<KikiPalette> {
  const KikiPalette({
    required this.background,
    required this.raised,
    required this.surface,
    required this.elevated,
    required this.hover,
    required this.line,
    required this.lineStrong,
    required this.text,
    required this.textSoft,
    required this.textFaint,
    required this.accent,
    required this.gold,
    required this.onGold,
    required this.rust,
    required this.grainOpacity,
    required this.isDark,
  });

  final Color background;
  final Color raised;
  final Color surface;
  final Color elevated;
  final Color hover;
  final Color line;
  final Color lineStrong;
  final Color text;
  final Color textSoft;
  final Color textFaint;

  /// Couleur d'accent lisible sur le fond (or en sombre, or profond en clair).
  final Color accent;

  /// Or « pellicule », utilisé en aplat (boutons, pastilles, lecture).
  final Color gold;
  final Color onGold;
  final Color rust;
  final double grainOpacity;
  final bool isDark;

  static const dark = KikiPalette(
    background: KikiZikColors.ink,
    raised: KikiZikColors.inkRaised,
    surface: KikiZikColors.inkSurface,
    elevated: KikiZikColors.inkElevated,
    hover: KikiZikColors.inkHover,
    line: KikiZikColors.inkLine,
    lineStrong: KikiZikColors.inkLineStrong,
    text: KikiZikColors.cream,
    textSoft: KikiZikColors.faint,
    textFaint: KikiZikColors.faintDim,
    accent: KikiZikColors.gold,
    gold: KikiZikColors.gold,
    onGold: KikiZikColors.onGold,
    rust: KikiZikColors.rust,
    grainOpacity: 0.05,
    isDark: true,
  );

  static const light = KikiPalette(
    background: KikiZikColors.paper,
    raised: KikiZikColors.paperRaised,
    surface: KikiZikColors.paperSurface,
    elevated: KikiZikColors.paperElevated,
    hover: KikiZikColors.paperHover,
    line: KikiZikColors.paperLine,
    lineStrong: KikiZikColors.paperLineStrong,
    text: KikiZikColors.paperInk,
    textSoft: KikiZikColors.paperInkSoft,
    textFaint: Color(0xFF85806F),
    accent: KikiZikColors.paperGold,
    gold: KikiZikColors.gold,
    onGold: KikiZikColors.onGold,
    rust: KikiZikColors.rust,
    grainOpacity: 0.07,
    isDark: false,
  );

  @override
  KikiPalette copyWith() => this;

  @override
  KikiPalette lerp(ThemeExtension<KikiPalette>? other, double t) {
    if (other is! KikiPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return KikiPalette(
      background: l(background, other.background),
      raised: l(raised, other.raised),
      surface: l(surface, other.surface),
      elevated: l(elevated, other.elevated),
      hover: l(hover, other.hover),
      line: l(line, other.line),
      lineStrong: l(lineStrong, other.lineStrong),
      text: l(text, other.text),
      textSoft: l(textSoft, other.textSoft),
      textFaint: l(textFaint, other.textFaint),
      accent: l(accent, other.accent),
      gold: l(gold, other.gold),
      onGold: l(onGold, other.onGold),
      rust: l(rust, other.rust),
      grainOpacity: grainOpacity + (other.grainOpacity - grainOpacity) * t,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension KikiThemeContext on BuildContext {
  KikiPalette get kiki =>
      Theme.of(this).extension<KikiPalette>() ?? KikiPalette.dark;
}

/// Styles typographiques réutilisables.
class KikiText {
  /// Grand titre condensé en capitales (façon affiche de cinéma).
  static TextStyle display(double size, {Color? color}) => TextStyle(
    fontFamily: KikiFonts.display,
    fontWeight: FontWeight.w800,
    fontSize: size,
    height: 0.95,
    letterSpacing: -size * 0.012,
    color: color,
  );

  /// Sur-titre monospace en capitales espacées.
  static TextStyle eyebrow({Color? color, double size = 11}) => TextStyle(
    fontFamily: KikiFonts.mono,
    fontWeight: FontWeight.w500,
    fontSize: size,
    height: 1.4,
    letterSpacing: size * 0.15,
    color: color,
  );

  /// Accent éditorial en italique serif.
  static TextStyle serif(double size, {Color? color}) => TextStyle(
    fontFamily: KikiFonts.serif,
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w400,
    fontSize: size,
    height: 1.2,
    letterSpacing: -size * 0.005,
    color: color,
  );

  /// Chiffres tabulaires monospace (durées, compteurs).
  static TextStyle mono({Color? color, double size = 12}) => TextStyle(
    fontFamily: KikiFonts.mono,
    fontWeight: FontWeight.w400,
    fontSize: size,
    letterSpacing: 0.2,
    color: color,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

class KikiZikTheme {
  static ThemeData dark() => _build(KikiPalette.dark, Brightness.dark);
  static ThemeData light() => _build(KikiPalette.light, Brightness.light);

  static ThemeData _build(KikiPalette p, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: isDark ? KikiZikColors.onGold : Colors.white,
      primaryContainer: p.elevated,
      onPrimaryContainer: p.text,
      secondary: p.gold,
      onSecondary: p.onGold,
      secondaryContainer: p.gold,
      onSecondaryContainer: p.onGold,
      tertiary: p.rust,
      onTertiary: KikiZikColors.cream,
      error: isDark ? const Color(0xFFE88A6F) : const Color(0xFFA8381F),
      onError: isDark ? KikiZikColors.ink : Colors.white,
      errorContainer: isDark ? const Color(0xFF3A1D14) : const Color(0xFFF6DDD3),
      onErrorContainer: isDark
          ? const Color(0xFFF6CDBE)
          : const Color(0xFF5A1A0B),
      surface: p.background,
      onSurface: p.text,
      onSurfaceVariant: p.textSoft,
      surfaceContainerLowest: p.background,
      surfaceContainerLow: p.raised,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.elevated,
      surfaceContainerHighest: p.hover,
      outline: p.line,
      outlineVariant: p.line,
      shadow: Colors.black,
      inverseSurface: p.text,
      onInverseSurface: p.background,
      inversePrimary: p.gold,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: KikiFonts.sans,
    );
    final textTheme = base.textTheme
        .apply(
          fontFamily: KikiFonts.sans,
          bodyColor: p.text,
          displayColor: p.text,
        )
        .copyWith(
          headlineSmall: KikiText.display(34, color: p.text),
          titleLarge: const TextStyle(
            fontFamily: KikiFonts.sans,
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: -0.3,
          ).copyWith(color: p.text),
          titleMedium: TextStyle(
            fontFamily: KikiFonts.sans,
            fontWeight: FontWeight.w600,
            fontSize: 16,
            letterSpacing: -0.15,
            color: p.text,
          ),
          bodyMedium: TextStyle(
            fontFamily: KikiFonts.sans,
            fontSize: 14,
            height: 1.4,
            color: p.text,
          ),
          bodySmall: TextStyle(
            fontFamily: KikiFonts.sans,
            fontSize: 12.5,
            height: 1.4,
            color: p.textSoft,
          ),
          labelLarge: const TextStyle(
            fontFamily: KikiFonts.sans,
            fontWeight: FontWeight.w700,
            fontSize: 14,
            letterSpacing: 0.1,
          ),
          labelSmall: TextStyle(
            fontFamily: KikiFonts.sans,
            fontSize: 11,
            letterSpacing: 0.2,
            color: p.textSoft,
          ),
        );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
    final inputRadius = BorderRadius.circular(12);

    return base.copyWith(
      colorScheme: scheme,
      textTheme: textTheme,
      extensions: [p],
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      dividerColor: p.line,
      cardColor: p.surface,
      splashFactory: InkSparkle.splashFactory,
      hoverColor: p.text.withValues(alpha: 0.05),
      highlightColor: p.text.withValues(alpha: 0.04),
      focusColor: p.accent.withValues(alpha: 0.18),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accent,
        selectionColor: p.gold.withValues(alpha: 0.35),
        selectionHandleColor: p.gold,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: p.textSoft, size: 20),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.textSoft,
          highlightColor: p.text.withValues(alpha: 0.08),
        ).copyWith(
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return p.text.withValues(alpha: 0.12);
            }
            if (states.contains(WidgetState.hovered)) {
              return p.text.withValues(alpha: 0.07);
            }
            return null;
          }),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return p.elevated;
            }
            if (states.contains(WidgetState.hovered)) {
              return KikiZikColors.goldBright;
            }
            return p.gold;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return p.textFaint;
            return p.onGold;
          }),
          overlayColor: WidgetStatePropertyAll(
            Colors.white.withValues(alpha: 0.12),
          ),
          elevation: const WidgetStatePropertyAll(0),
          padding: const WidgetStatePropertyAll(buttonPadding),
          shape: WidgetStatePropertyAll(buttonShape),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
          iconSize: const WidgetStatePropertyAll(20),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          side: BorderSide(color: p.lineStrong),
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered)) {
              return p.text.withValues(alpha: 0.06);
            }
            return Colors.transparent;
          }),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        hintStyle: TextStyle(color: p.textFaint, fontFamily: KikiFonts.sans),
        prefixIconColor: p.textSoft,
        suffixIconColor: p.textSoft,
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: p.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: p.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: p.lineStrong, width: 1.2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.gold,
        disabledColor: p.elevated,
        side: BorderSide(color: p.line),
        shape: const StadiumBorder(),
        showCheckmark: false,
        labelStyle: TextStyle(
          fontFamily: KikiFonts.sans,
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: p.text,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: KikiFonts.sans,
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: p.onGold,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        deleteIconColor: p.textSoft,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return p.gold;
            return Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return p.onGold;
            return p.text;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: p.lineStrong)),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelLarge?.copyWith(fontSize: 13),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 6,
          elevation: 2,
        ),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        activeTrackColor: p.gold,
        inactiveTrackColor: p.text.withValues(alpha: 0.14),
        thumbColor: isDark ? KikiZikColors.cream : p.text,
        overlayColor: p.gold.withValues(alpha: 0.18),
        disabledActiveTrackColor: p.line,
        disabledInactiveTrackColor: p.line,
        disabledThumbColor: p.lineStrong,
        trackShape: const RoundedRectSliderTrackShape(),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.onGold;
          return p.textSoft;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.gold;
          return p.elevated;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.gold;
          return p.lineStrong;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.gold,
        linearTrackColor: p.text.withValues(alpha: 0.12),
        circularTrackColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.raised,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.gold,
        elevation: 0,
        height: 66,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: p.onGold, size: 22);
          }
          return IconThemeData(color: p.textSoft, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: KikiFonts.sans,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? p.text : p.textSoft,
          );
        }),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.textSoft,
        textColor: p.text,
        selectedColor: p.accent,
        selectedTileColor: p.elevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.elevated,
        surfaceTintColor: Colors.transparent,
        elevation: 12,
        shadowColor: Colors.black.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: p.line),
        ),
        textStyle: TextStyle(
          fontFamily: KikiFonts.sans,
          fontSize: 14,
          color: p.text,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 24,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: p.line),
        ),
        titleTextStyle: KikiText.display(30, color: p.text),
        contentTextStyle: TextStyle(
          fontFamily: KikiFonts.sans,
          fontSize: 14,
          color: p.textSoft,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: p.surface,
        showDragHandle: true,
        dragHandleColor: p.lineStrong,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? KikiZikColors.cream : KikiZikColors.ink,
        contentTextStyle: TextStyle(
          fontFamily: KikiFonts.sans,
          fontWeight: FontWeight.w600,
          color: isDark ? KikiZikColors.ink : KikiZikColors.cream,
        ),
        actionTextColor: isDark ? KikiZikColors.goldDeep : KikiZikColors.gold,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isDark ? KikiZikColors.cream : KikiZikColors.ink,
          borderRadius: BorderRadius.circular(6),
        ),
        textStyle: TextStyle(
          fontFamily: KikiFonts.sans,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isDark ? KikiZikColors.ink : KikiZikColors.cream,
        ),
        waitDuration: const Duration(milliseconds: 450),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(p.text.withValues(alpha: 0.18)),
        radius: const Radius.circular(8),
        thickness: const WidgetStatePropertyAll(6),
      ),
    );
  }
}
