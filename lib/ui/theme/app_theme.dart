import 'package:flutter/material.dart';

/// Material You theme reproduced 1:1 from GPT Mobile (Taewan-P/gpt_mobile).
///
/// All colors below are copied verbatim from the reference project's
/// `presentation/theme/Color.kt` (the standard, non-contrast light/dark
/// schemes). Shapes mirror `AppShapes` there: small 12, medium 20, large 28.
class AppTheme {
  /// Optional font family override, used by the screenshot tool to load a CJK
  /// font in the headless test environment. Null in production.
  static String? fontFamily;

  // ---- Light scheme (Color.kt: *Light) ----------------------------------
  static const Color lightPrimary = Color(0xFF1A6B51);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFA6F2D2);
  static const Color lightOnPrimaryContainer = Color(0xFF002116);
  static const Color lightSecondary = Color(0xFF4C6359);
  static const Color lightOnSecondary = Color(0xFFFFFFFF);
  static const Color lightSecondaryContainer = Color(0xFFCEE9DB);
  static const Color lightOnSecondaryContainer = Color(0xFF092017);
  static const Color lightTertiary = Color(0xFF3F6375);
  static const Color lightOnTertiary = Color(0xFFFFFFFF);
  static const Color lightTertiaryContainer = Color(0xFFC2E8FD);
  static const Color lightOnTertiaryContainer = Color(0xFF001F2A);
  static const Color lightError = Color(0xFFBA1A1A);
  static const Color lightOnError = Color(0xFFFFFFFF);
  static const Color lightErrorContainer = Color(0xFFFFDAD6);
  static const Color lightOnErrorContainer = Color(0xFF410002);
  static const Color lightBackground = Color(0xFFF5FBF5);
  static const Color lightOnBackground = Color(0xFF171D1A);
  static const Color lightSurface = Color(0xFFF5FBF5);
  static const Color lightOnSurface = Color(0xFF171D1A);
  static const Color lightSurfaceVariant = Color(0xFFDBE5DE);
  static const Color lightOnSurfaceVariant = Color(0xFF404944);
  static const Color lightOutline = Color(0xFF707974);
  static const Color lightOutlineVariant = Color(0xFFBFC9C2);
  static const Color lightInverseSurface = Color(0xFF2C322E);
  static const Color lightInverseOnSurface = Color(0xFFECF2ED);
  static const Color lightInversePrimary = Color(0xFF8AD6B6);
  // Surface container roles (surfaceContainerLow is the list/card background).
  static const Color lightSurfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color lightSurfaceContainerLow = Color(0xFFEFF5F0);
  static const Color lightSurfaceContainer = Color(0xFFE9EFEA);
  static const Color lightSurfaceContainerHigh = Color(0xFFE4EAE4);
  static const Color lightSurfaceContainerHighest = Color(0xFFDEE4DF);

  // ---- Dark scheme (Color.kt: *Dark) ------------------------------------
  static const Color darkPrimary = Color(0xFF8AD6B6);
  static const Color darkOnPrimary = Color(0xFF003828);
  static const Color darkPrimaryContainer = Color(0xFF00513C);
  static const Color darkOnPrimaryContainer = Color(0xFFA6F2D2);
  static const Color darkSecondary = Color(0xFFB3CCBF);
  static const Color darkOnSecondary = Color(0xFF1E352C);
  static const Color darkSecondaryContainer = Color(0xFF354B41);
  static const Color darkOnSecondaryContainer = Color(0xFFCEE9DB);
  static const Color darkTertiary = Color(0xFFA6CCE0);
  static const Color darkOnTertiary = Color(0xFF0A3545);
  static const Color darkTertiaryContainer = Color(0xFF264B5C);
  static const Color darkOnTertiaryContainer = Color(0xFFC2E8FD);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkOnError = Color(0xFF690005);
  static const Color darkErrorContainer = Color(0xFF93000A);
  static const Color darkOnErrorContainer = Color(0xFFFFDAD6);
  static const Color darkBackground = Color(0xFF0F1512);
  static const Color darkOnBackground = Color(0xFFDEE4DF);
  static const Color darkSurface = Color(0xFF0F1512);
  static const Color darkOnSurface = Color(0xFFDEE4DF);
  static const Color darkSurfaceVariant = Color(0xFF404944);
  static const Color darkOnSurfaceVariant = Color(0xFFBFC9C2);
  static const Color darkOutline = Color(0xFF89938D);
  static const Color darkOutlineVariant = Color(0xFF404944);
  static const Color darkInverseSurface = Color(0xFFDEE4DF);
  static const Color darkInverseOnSurface = Color(0xFF2C322E);
  static const Color darkInversePrimary = Color(0xFF1A6B51);
  static const Color darkSurfaceContainerLowest = Color(0xFF0A0F0D);
  static const Color darkSurfaceContainerLow = Color(0xFF171D1A);
  static const Color darkSurfaceContainer = Color(0xFF1B211E);
  static const Color darkSurfaceContainerHigh = Color(0xFF252B28);
  static const Color darkSurfaceContainerHighest = Color(0xFF303633);

  /// Brand green used by the GPT Mobile logo bubble.
  static const Color brandGreen = Color(0xFF00A67D);

  static ThemeData light() => _base(Brightness.light);

  static ThemeData dark() => _base(Brightness.dark);

  /// Resolve the surface-container role for the current brightness. Flutter 3.0
  /// has no `surfaceContainerLow`, so these are plain constants used directly
  /// by the screens (matching the reference's `surfaceContainerLow` / `High`).
  static Color surfaceContainerLow(Brightness b) =>
      b == Brightness.dark ? darkSurfaceContainerLow : lightSurfaceContainerLow;

  static Color surfaceContainerHigh(Brightness b) =>
      b == Brightness.dark ? darkSurfaceContainerHigh : lightSurfaceContainerHigh;

  static ThemeData _base(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: lightPrimary,
      brightness: brightness,
    ).copyWith(
      primary: isDark ? darkPrimary : lightPrimary,
      onPrimary: isDark ? darkOnPrimary : lightOnPrimary,
      primaryContainer: isDark ? darkPrimaryContainer : lightPrimaryContainer,
      onPrimaryContainer:
          isDark ? darkOnPrimaryContainer : lightOnPrimaryContainer,
      secondary: isDark ? darkSecondary : lightSecondary,
      onSecondary: isDark ? darkOnSecondary : lightOnSecondary,
      secondaryContainer:
          isDark ? darkSecondaryContainer : lightSecondaryContainer,
      onSecondaryContainer:
          isDark ? darkOnSecondaryContainer : lightOnSecondaryContainer,
      tertiary: isDark ? darkTertiary : lightTertiary,
      onTertiary: isDark ? darkOnTertiary : lightOnTertiary,
      tertiaryContainer: isDark ? darkTertiaryContainer : lightTertiaryContainer,
      onTertiaryContainer:
          isDark ? darkOnTertiaryContainer : lightOnTertiaryContainer,
      error: isDark ? darkError : lightError,
      onError: isDark ? darkOnError : lightOnError,
      errorContainer: isDark ? darkErrorContainer : lightErrorContainer,
      onErrorContainer:
          isDark ? darkOnErrorContainer : lightOnErrorContainer,
      background: isDark ? darkBackground : lightBackground,
      onBackground: isDark ? darkOnBackground : lightOnBackground,
      surface: isDark ? darkSurface : lightSurface,
      onSurface: isDark ? darkOnSurface : lightOnSurface,
      surfaceVariant: isDark ? darkSurfaceVariant : lightSurfaceVariant,
      onSurfaceVariant: isDark ? darkOnSurfaceVariant : lightOnSurfaceVariant,
      outline: isDark ? darkOutline : lightOutline,
      inverseSurface: isDark ? darkInverseSurface : lightInverseSurface,
      inversePrimary: isDark ? darkInversePrimary : lightInversePrimary,
      surfaceTint: isDark ? darkPrimary : lightPrimary,
    );

    final containerLow =
        isDark ? darkSurfaceContainerLow : lightSurfaceContainerLow;
    final containerHigh =
        isDark ? darkSurfaceContainerHigh : lightSurfaceContainerHigh;
    final containerHighest =
        isDark ? darkSurfaceContainerHighest : lightSurfaceContainerHighest;

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      // Shapes: small 12 / medium 20 / large 28 (AppShapes in Theme.kt).
      cardTheme: CardTheme(
        elevation: 0,
        color: containerLow,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
        iconTheme: IconThemeData(color: scheme.onSurface),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: containerHigh,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: containerLow,
        selectedColor: scheme.primaryContainer,
        checkmarkColor: scheme.primary,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        labelStyle: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
        secondaryLabelStyle: TextStyle(color: scheme.primary),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          primary: scheme.primary,
          onPrimary: scheme.onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          primary: scheme.primary,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected)) return scheme.onPrimary;
          return null;
        }),
        trackColor: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected)) return scheme.primary;
          return null;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        thumbColor: scheme.primary,
        overlayColor: scheme.primary.withOpacity(0.16),
      ),
      dividerColor: scheme.outline,
      dialogBackgroundColor: containerHighest,
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: containerLow,
        modalBackgroundColor: containerLow,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      visualDensity: VisualDensity.adaptivePlatformDensity,
      textTheme: _textTheme(scheme),
    );
  }

  static TextTheme _textTheme(ColorScheme scheme) {
    return TextTheme(
      displaySmall: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w400,
          color: scheme.onSurface,
          letterSpacing: 0),
      headlineSmall: TextStyle(
          fontSize: 24, fontWeight: FontWeight.w400, color: scheme.onSurface),
      titleLarge: TextStyle(
          fontSize: 22, fontWeight: FontWeight.w400, color: scheme.onSurface),
      titleMedium: TextStyle(
          fontSize: 16, fontWeight: FontWeight.w500, color: scheme.onSurface),
      titleSmall: TextStyle(
          fontSize: 14, fontWeight: FontWeight.w500, color: scheme.onSurface),
      bodyLarge: TextStyle(fontSize: 16, color: scheme.onSurface),
      bodyMedium: TextStyle(fontSize: 14, color: scheme.onSurface),
      bodySmall: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
      labelLarge: TextStyle(
          fontSize: 14, fontWeight: FontWeight.w500, color: scheme.onSurface),
    );
  }
}
