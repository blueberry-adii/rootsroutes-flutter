import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// =====================================================================
// SINGLE SOURCE OF TRUTH — change values here and the whole app follows.
//
// - Material colors (primary / secondary / surface / error / etc.) flow
//   through ThemeData.colorScheme. Widgets read them via Theme.of(context).
// - Non-Material semantic colors (roots, safety high/moderate/caution,
//   ocean, roots-soft backgrounds, gradients) are exposed via the
//   `RRColors` ThemeExtension so they too flow through Theme.of(context).
// - `AppColors` remains for `const` widget usage (padding, gradients,
//   painters) — but every value comes from here.
// =====================================================================

class AppColors {
  AppColors._();

  // ---- Brand primary (roots / forest) --------------------------------
  static const Color primary = Color(0xFF114232);
  static const Color primaryDark = Color(0xFF0A291E);
  static const Color primarySoft = Color(0xFFE2ECE9);
  static const Color onPrimary = Colors.white;

  // ---- Accent (sunset / clay) ---------------------------------------
  static const Color accent = Color(0xFFD06A4C);
  static const Color accentSoft = Color(0xFFF7ECE8);

  // ---- Secondary (ocean / routes) -----------------------------------
  static const Color ocean = Color(0xFF2C5E6E);
  static const Color oceanSoft = Color(0xFFE3EDF0);

  // ---- Roots (culture) ----------------------------------------------
  static const Color roots = Color(0xFF6A4F3B);
  static const Color rootsSoft = Color(0xFFF5EBE0);

  // ---- Safety indicators --------------------------------------------
  static const Color safe = Color(0xFF3A8657);
  static const Color caution = Color(0xFFDCA11D);
  static const Color risk = Color(0xFFB23B3B);

  // ---- Neutrals ------------------------------------------------------
  static const Color background = Color(0xFFFDFBF7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF5EFEB);
  static const Color textPrimary = Color(0xFF1A231F);
  static const Color textSecondary = Color(0xFF55635D);
  static const Color textMuted = Color(0xFF889991);
  static const Color divider = Color(0xFFEAE3DB);

  // ---- Gradients -----------------------------------------------------
  static const List<Color> heroGradient = [primary, ocean];
  static const List<Color> sunsetGradient = [accent, risk];
}

/// Dark-mode palette. Same hue family as [AppColors] but shifted so contrast
/// works on dark backgrounds.
class AppColorsDark {
  AppColorsDark._();

  // Brighter primary so it stays legible on dark surfaces.
  static const Color primary = Color(0xFF5FB894);
  static const Color primarySoft = Color(0xFF1B3A2E);
  static const Color onPrimary = Color(0xFF06231A);

  static const Color accent = Color(0xFFE8916F);
  static const Color accentSoft = Color(0xFF3A241D);

  static const Color ocean = Color(0xFF7EB6C4);
  static const Color oceanSoft = Color(0xFF20363E);

  static const Color roots = Color(0xFFC7A585);
  static const Color rootsSoft = Color(0xFF3A2D22);

  static const Color safe = Color(0xFF6BC48B);
  static const Color caution = Color(0xFFE9C25E);
  static const Color risk = Color(0xFFE87878);

  static const Color background = Color(0xFF10160F);
  static const Color surface = Color(0xFF1E2620);
  // Bumped brighter so chips/badges stand out from surface/background.
  static const Color surfaceAlt = Color(0xFF303A33);
  static const Color textPrimary = Color(0xFFEDEEEA);
  static const Color textSecondary = Color(0xFFB6BEB8);
  static const Color textMuted = Color(0xFF7E8681);
  static const Color divider = Color(0xFF2E3730);

  static const List<Color> heroGradient = [Color(0xFF16352A), Color(0xFF20404C)];
  static const List<Color> sunsetGradient = [Color(0xFF6A2F22), Color(0xFF4B1414)];
}

/// Non-Material semantic colors exposed via ThemeExtension so widgets can do
/// `Theme.of(context).extension<RRColors>()!.roots` and the whole app rebuilds
/// on theme change.
@immutable
class RRColors extends ThemeExtension<RRColors> {
  // Neutrals — flip with theme.
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color divider;

  // Brand accents — light/dark variants defined for readability.
  final Color primary;
  final Color primarySoft;
  final Color accent;
  final Color accentSoft;
  final Color roots;
  final Color rootsSoft;
  final Color ocean;
  final Color oceanSoft;
  final Color safe;
  final Color caution;
  final Color risk;

  final List<Color> heroGradient;
  final List<Color> sunsetGradient;

  const RRColors({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.divider,
    required this.primary,
    required this.primarySoft,
    required this.accent,
    required this.accentSoft,
    required this.roots,
    required this.rootsSoft,
    required this.ocean,
    required this.oceanSoft,
    required this.safe,
    required this.caution,
    required this.risk,
    required this.heroGradient,
    required this.sunsetGradient,
  });

  static const light = RRColors(
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceAlt: AppColors.surfaceAlt,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    divider: AppColors.divider,
    primary: AppColors.primary,
    primarySoft: AppColors.primarySoft,
    accent: AppColors.accent,
    accentSoft: AppColors.accentSoft,
    roots: AppColors.roots,
    rootsSoft: AppColors.rootsSoft,
    ocean: AppColors.ocean,
    oceanSoft: AppColors.oceanSoft,
    safe: AppColors.safe,
    caution: AppColors.caution,
    risk: AppColors.risk,
    heroGradient: AppColors.heroGradient,
    sunsetGradient: AppColors.sunsetGradient,
  );

  static const dark = RRColors(
    background: AppColorsDark.background,
    surface: AppColorsDark.surface,
    surfaceAlt: AppColorsDark.surfaceAlt,
    textPrimary: AppColorsDark.textPrimary,
    textSecondary: AppColorsDark.textSecondary,
    textMuted: AppColorsDark.textMuted,
    divider: AppColorsDark.divider,
    primary: AppColorsDark.primary,
    primarySoft: AppColorsDark.primarySoft,
    accent: AppColorsDark.accent,
    accentSoft: AppColorsDark.accentSoft,
    roots: AppColorsDark.roots,
    rootsSoft: AppColorsDark.rootsSoft,
    ocean: AppColorsDark.ocean,
    oceanSoft: AppColorsDark.oceanSoft,
    safe: AppColorsDark.safe,
    caution: AppColorsDark.caution,
    risk: AppColorsDark.risk,
    heroGradient: AppColorsDark.heroGradient,
    sunsetGradient: AppColorsDark.sunsetGradient,
  );

  @override
  RRColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? divider,
    Color? primary,
    Color? primarySoft,
    Color? accent,
    Color? accentSoft,
    Color? roots,
    Color? rootsSoft,
    Color? ocean,
    Color? oceanSoft,
    Color? safe,
    Color? caution,
    Color? risk,
    List<Color>? heroGradient,
    List<Color>? sunsetGradient,
  }) =>
      RRColors(
        background: background ?? this.background,
        surface: surface ?? this.surface,
        surfaceAlt: surfaceAlt ?? this.surfaceAlt,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        textMuted: textMuted ?? this.textMuted,
        divider: divider ?? this.divider,
        primary: primary ?? this.primary,
        primarySoft: primarySoft ?? this.primarySoft,
        accent: accent ?? this.accent,
        accentSoft: accentSoft ?? this.accentSoft,
        roots: roots ?? this.roots,
        rootsSoft: rootsSoft ?? this.rootsSoft,
        ocean: ocean ?? this.ocean,
        oceanSoft: oceanSoft ?? this.oceanSoft,
        safe: safe ?? this.safe,
        caution: caution ?? this.caution,
        risk: risk ?? this.risk,
        heroGradient: heroGradient ?? this.heroGradient,
        sunsetGradient: sunsetGradient ?? this.sunsetGradient,
      );

  @override
  RRColors lerp(ThemeExtension<RRColors>? other, double t) {
    if (other is! RRColors) return this;
    return RRColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      roots: Color.lerp(roots, other.roots, t)!,
      rootsSoft: Color.lerp(rootsSoft, other.rootsSoft, t)!,
      ocean: Color.lerp(ocean, other.ocean, t)!,
      oceanSoft: Color.lerp(oceanSoft, other.oceanSoft, t)!,
      safe: Color.lerp(safe, other.safe, t)!,
      caution: Color.lerp(caution, other.caution, t)!,
      risk: Color.lerp(risk, other.risk, t)!,
      heroGradient: heroGradient,
      sunsetGradient: sunsetGradient,
    );
  }
}

extension RRColorsX on BuildContext {
  RRColors get rr => Theme.of(this).extension<RRColors>()!;
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.accent,
      surface: AppColors.surface,
      error: AppColors.risk,
      brightness: Brightness.light,
    ).copyWith(
      surfaceContainerHighest: AppColors.surfaceAlt,
      outlineVariant: AppColors.divider,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      extensions: const [RRColors.light],
    );

    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
        .apply(
            bodyColor: AppColors.textPrimary,
            displayColor: AppColors.textPrimary);
    final displayFont = GoogleFonts.fraunces(
      textStyle: const TextStyle(color: AppColors.textPrimary),
    );

    return base.copyWith(
      textTheme: textTheme.copyWith(
        displayLarge: displayFont.copyWith(
          fontSize: 40,
          fontWeight: FontWeight.w600,
          height: 1.1,
        ),
        displayMedium: displayFont.copyWith(
          fontSize: 30,
          fontWeight: FontWeight.w600,
          height: 1.15,
        ),
        headlineLarge: displayFont.copyWith(
          fontSize: 26,
          fontWeight: FontWeight.w600,
        ),
        headlineMedium: displayFont.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium:
            textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        bodyLarge: textTheme.bodyLarge?.copyWith(color: AppColors.textPrimary),
        bodyMedium:
            textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        labelLarge:
            textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHighest,
        selectedColor: AppColors.primarySoft,
        side: BorderSide.none,
        labelStyle: TextStyle(color: scheme.onSurface),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: scheme.primary, width: 1.4),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        hintStyle: const TextStyle(color: AppColors.textMuted),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: AppColors.primarySoft,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.primaryDark,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColorsDark.primary,
      primary: AppColorsDark.primary,
      onPrimary: AppColorsDark.onPrimary,
      secondary: AppColorsDark.accent,
      surface: AppColorsDark.surface,
      error: AppColorsDark.risk,
      brightness: Brightness.dark,
    ).copyWith(
      surfaceContainerHighest: AppColorsDark.surfaceAlt,
      outlineVariant: AppColorsDark.divider,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColorsDark.background,
      extensions: const [RRColors.dark],
    );

    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: AppColorsDark.textPrimary,
      displayColor: AppColorsDark.textPrimary,
    );
    final displayFont = GoogleFonts.fraunces(
      textStyle: const TextStyle(color: AppColorsDark.textPrimary),
    );

    return base.copyWith(
      textTheme: textTheme.copyWith(
        displayLarge: displayFont.copyWith(
          fontSize: 40,
          fontWeight: FontWeight.w600,
          height: 1.1,
        ),
        displayMedium: displayFont.copyWith(
          fontSize: 30,
          fontWeight: FontWeight.w600,
          height: 1.15,
        ),
        headlineLarge: displayFont.copyWith(
          fontSize: 26,
          fontWeight: FontWeight.w600,
        ),
        headlineMedium: displayFont.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        titleLarge:
            textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium:
            textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        bodyLarge:
            textTheme.bodyLarge?.copyWith(color: AppColorsDark.textPrimary),
        bodyMedium:
            textTheme.bodyMedium?.copyWith(color: AppColorsDark.textSecondary),
        labelLarge:
            textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColorsDark.background,
        foregroundColor: AppColorsDark.textPrimary,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHighest,
        selectedColor: AppColorsDark.primarySoft,
        side: BorderSide.none,
        labelStyle: TextStyle(color: scheme.onSurface),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size.fromHeight(52),
          side: BorderSide(color: scheme.primary, width: 1.4),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        labelStyle: const TextStyle(color: AppColorsDark.textSecondary),
        hintStyle: const TextStyle(color: AppColorsDark.textMuted),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: AppColorsDark.primarySoft,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColorsDark.surfaceAlt,
        contentTextStyle: const TextStyle(color: AppColorsDark.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
