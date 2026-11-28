import 'package:flutter/material.dart';

/// Full Material 3 colour roles.
///
/// Flutter 3.0 predates `ColorScheme.surfaceContainer*`, so the complete set of
/// roles is carried by a [ThemeExtension] instead. Every value is copied
/// verbatim from GPT Mobile's `Color.kt`, which is a Material Theme Builder
/// export of the app's seed colour.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.onTertiary,
    required this.tertiaryContainer,
    required this.onTertiaryContainer,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.background,
    required this.onBackground,
    required this.surface,
    required this.onSurface,
    required this.surfaceVariant,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.surfaceDim,
    required this.surfaceBright,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.inversePrimary,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color onTertiary;
  final Color tertiaryContainer;
  final Color onTertiaryContainer;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color background;
  final Color onBackground;
  final Color surface;
  final Color onSurface;
  final Color surfaceVariant;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color surfaceDim;
  final Color surfaceBright;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color inverseSurface;
  final Color onInverseSurface;
  final Color inversePrimary;

  static const AppPalette light = AppPalette(
    primary: Color(0xFF1A6B51),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFA6F2D2),
    onPrimaryContainer: Color(0xFF002116),
    secondary: Color(0xFF4C6359),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFCEE9DB),
    onSecondaryContainer: Color(0xFF092017),
    tertiary: Color(0xFF3F6375),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFC2E8FD),
    onTertiaryContainer: Color(0xFF001F2A),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    background: Color(0xFFF5FBF5),
    onBackground: Color(0xFF171D1A),
    surface: Color(0xFFF5FBF5),
    onSurface: Color(0xFF171D1A),
    surfaceVariant: Color(0xFFDBE5DE),
    onSurfaceVariant: Color(0xFF404944),
    outline: Color(0xFF707974),
    outlineVariant: Color(0xFFBFC9C2),
    surfaceDim: Color(0xFFD6DBD6),
    surfaceBright: Color(0xFFF5FBF5),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFEFF5F0),
    surfaceContainer: Color(0xFFE9EFEA),
    surfaceContainerHigh: Color(0xFFE4EAE4),
    surfaceContainerHighest: Color(0xFFDEE4DF),
    inverseSurface: Color(0xFF2C322E),
    onInverseSurface: Color(0xFFECF2ED),
    inversePrimary: Color(0xFF8AD6B6),
  );

  static const AppPalette dark = AppPalette(
    primary: Color(0xFF8AD6B6),
    onPrimary: Color(0xFF003828),
    primaryContainer: Color(0xFF00513C),
    onPrimaryContainer: Color(0xFFA6F2D2),
    secondary: Color(0xFFB3CCBF),
    onSecondary: Color(0xFF1E352C),
    secondaryContainer: Color(0xFF354B41),
    onSecondaryContainer: Color(0xFFCEE9DB),
    tertiary: Color(0xFFA6CCE0),
    onTertiary: Color(0xFF0A3545),
    tertiaryContainer: Color(0xFF264B5C),
    onTertiaryContainer: Color(0xFFC2E8FD),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    background: Color(0xFF0F1512),
    onBackground: Color(0xFFDEE4DF),
    surface: Color(0xFF0F1512),
    onSurface: Color(0xFFDEE4DF),
    surfaceVariant: Color(0xFF404944),
    onSurfaceVariant: Color(0xFFBFC9C2),
    outline: Color(0xFF89938D),
    outlineVariant: Color(0xFF404944),
    surfaceDim: Color(0xFF0F1512),
    surfaceBright: Color(0xFF343B37),
    surfaceContainerLowest: Color(0xFF0A0F0D),
    surfaceContainerLow: Color(0xFF171D1A),
    surfaceContainer: Color(0xFF1B211E),
    surfaceContainerHigh: Color(0xFF252B28),
    surfaceContainerHighest: Color(0xFF303633),
    inverseSurface: Color(0xFFDEE4DF),
    onInverseSurface: Color(0xFF2C322E),
    inversePrimary: Color(0xFF1A6B51),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) {
      return this;
    }
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return AppPalette(
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      primaryContainer: mix(primaryContainer, other.primaryContainer),
      onPrimaryContainer: mix(onPrimaryContainer, other.onPrimaryContainer),
      secondary: mix(secondary, other.secondary),
      onSecondary: mix(onSecondary, other.onSecondary),
      secondaryContainer: mix(secondaryContainer, other.secondaryContainer),
      onSecondaryContainer:
          mix(onSecondaryContainer, other.onSecondaryContainer),
      tertiary: mix(tertiary, other.tertiary),
      onTertiary: mix(onTertiary, other.onTertiary),
      tertiaryContainer: mix(tertiaryContainer, other.tertiaryContainer),
      onTertiaryContainer: mix(onTertiaryContainer, other.onTertiaryContainer),
      error: mix(error, other.error),
      onError: mix(onError, other.onError),
      errorContainer: mix(errorContainer, other.errorContainer),
      onErrorContainer: mix(onErrorContainer, other.onErrorContainer),
      background: mix(background, other.background),
      onBackground: mix(onBackground, other.onBackground),
      surface: mix(surface, other.surface),
      onSurface: mix(onSurface, other.onSurface),
      surfaceVariant: mix(surfaceVariant, other.surfaceVariant),
      onSurfaceVariant: mix(onSurfaceVariant, other.onSurfaceVariant),
      outline: mix(outline, other.outline),
      outlineVariant: mix(outlineVariant, other.outlineVariant),
      surfaceDim: mix(surfaceDim, other.surfaceDim),
      surfaceBright: mix(surfaceBright, other.surfaceBright),
      surfaceContainerLowest:
          mix(surfaceContainerLowest, other.surfaceContainerLowest),
      surfaceContainerLow: mix(surfaceContainerLow, other.surfaceContainerLow),
      surfaceContainer: mix(surfaceContainer, other.surfaceContainer),
      surfaceContainerHigh:
          mix(surfaceContainerHigh, other.surfaceContainerHigh),
      surfaceContainerHighest:
          mix(surfaceContainerHighest, other.surfaceContainerHighest),
      inverseSurface: mix(inverseSurface, other.inverseSurface),
      onInverseSurface: mix(onInverseSurface, other.onInverseSurface),
      inversePrimary: mix(inversePrimary, other.inversePrimary),
    );
  }
}

/// Shorthand: `context.palette.surfaceContainerLow`.
extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}

/// Material 3 corner radii, matching GPT Mobile's `AppShapes`.
class AppRadius {
  const AppRadius._();

  static const double small = 12;
  static const double medium = 20;
  static const double large = 28;

  static const BorderRadius smallAll = BorderRadius.all(Radius.circular(small));
  static const BorderRadius mediumAll =
      BorderRadius.all(Radius.circular(medium));
  static const BorderRadius largeAll = BorderRadius.all(Radius.circular(large));
}

class AppTheme {
  const AppTheme._();

  /// [fontFamily] overrides the default `Roboto` family. Production builds
  /// leave it null so the platform resolves CJK glyphs through its own font
  /// fallback chain; the screenshot renderer injects a bundled CJK face.
  static ThemeData light({String? fontFamily}) =>
      _build(AppPalette.light, Brightness.light, fontFamily);

  static ThemeData dark({String? fontFamily}) =>
      _build(AppPalette.dark, Brightness.dark, fontFamily);

  static ThemeData _build(
    AppPalette palette,
    Brightness brightness,
    String? fontFamily,
  ) {
    final ColorScheme scheme = ColorScheme(
      brightness: brightness,
      primary: palette.primary,
      onPrimary: palette.onPrimary,
      primaryContainer: palette.primaryContainer,
      onPrimaryContainer: palette.onPrimaryContainer,
      secondary: palette.secondary,
      onSecondary: palette.onSecondary,
      secondaryContainer: palette.secondaryContainer,
      onSecondaryContainer: palette.onSecondaryContainer,
      tertiary: palette.tertiary,
      onTertiary: palette.onTertiary,
      tertiaryContainer: palette.tertiaryContainer,
      onTertiaryContainer: palette.onTertiaryContainer,
      error: palette.error,
      onError: palette.onError,
      errorContainer: palette.errorContainer,
      onErrorContainer: palette.onErrorContainer,
      surface: palette.surface,
      onSurface: palette.onSurface,
      surfaceVariant: palette.surfaceVariant,
      onSurfaceVariant: palette.onSurfaceVariant,
      outline: palette.outline,
      background: palette.background,
      onBackground: palette.onBackground,
      inverseSurface: palette.inverseSurface,
      onInverseSurface: palette.onInverseSurface,
      inversePrimary: palette.inversePrimary,
    );

    // GPT Mobile ships the stock Material 3 type scale; ThemeData's 2021
    // typography is the identical spec, so no font sizes are overridden.
    final TextTheme text =
        Typography.material2021(platform: TargetPlatform.android).black.apply(
              bodyColor: palette.onSurface,
              displayColor: palette.onSurface,
              fontFamily: fontFamily,
            );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      extensions: <ThemeExtension<dynamic>>[palette],
      fontFamily: fontFamily,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: palette.onBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge!.copyWith(
          color: palette.onBackground,
          fontWeight: FontWeight.w400,
        ),
      ),
      cardTheme: const CardTheme(
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        color: null,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mediumAll),
      ),
      dividerTheme: DividerThemeData(
        color: palette.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          primary: palette.primary,
          minimumSize: const Size(64, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          textStyle: text.labelLarge,
          shape: const StadiumBorder(),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          primary: palette.primary,
          onPrimary: palette.onPrimary,
          elevation: 0,
          minimumSize: const Size(64, 40),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          textStyle: text.labelLarge,
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          primary: palette.primary,
          side: BorderSide(color: palette.outline),
          minimumSize: const Size(64, 40),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          textStyle: text.labelLarge,
          shape: const StadiumBorder(),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.primaryContainer,
        foregroundColor: palette.onPrimaryContainer,
        elevation: 3,
        focusElevation: 3,
        hoverElevation: 3,
        highlightElevation: 3,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        extendedTextStyle: text.labelLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surfaceContainer,
        indicatorColor: palette.secondaryContainer,
        elevation: 0,
        height: 80,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: MaterialStateProperty.resolveWith(
          (Set<MaterialState> states) => IconThemeData(
            size: 24,
            color: states.contains(MaterialState.selected)
                ? palette.onSecondaryContainer
                : palette.onSurfaceVariant,
          ),
        ),
        labelTextStyle: MaterialStateProperty.resolveWith(
          (Set<MaterialState> states) => text.labelMedium!.copyWith(
            color: states.contains(MaterialState.selected)
                ? palette.onSurface
                : palette.onSurfaceVariant,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surfaceContainerLow,
        modalBackgroundColor: palette.surfaceContainerLow,
        elevation: 0,
        modalElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: palette.surfaceContainerHigh,
        elevation: 6,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.largeAll),
        titleTextStyle: text.headlineSmall!.copyWith(
          color: palette.onSurface,
          fontWeight: FontWeight.w400,
        ),
        contentTextStyle: text.bodyMedium!.copyWith(
          color: palette.onSurfaceVariant,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.inverseSurface,
        contentTextStyle: text.bodyMedium!.copyWith(
          color: palette.onInverseSurface,
        ),
        elevation: 3,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: MaterialStateProperty.resolveWith(
          (Set<MaterialState> states) {
            if (states.contains(MaterialState.selected)) {
              return palette.onPrimary;
            }
            return states.contains(MaterialState.disabled)
                ? palette.onSurface.withOpacity(0.38)
                : palette.outline;
          },
        ),
        trackColor: MaterialStateProperty.resolveWith(
          (Set<MaterialState> states) => states.contains(MaterialState.selected)
              ? palette.primary
              : palette.surfaceContainerHighest,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.primary,
        inactiveTrackColor: palette.secondaryContainer,
        thumbColor: palette.primary,
        overlayColor: palette.primary.withOpacity(0.12),
        valueIndicatorColor: palette.primary,
        trackHeight: 4,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.primary,
        linearTrackColor: palette.secondaryContainer,
        circularTrackColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: palette.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: palette.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: palette.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: palette.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: palette.error, width: 2),
        ),
        labelStyle: text.bodyLarge!.copyWith(color: palette.onSurfaceVariant),
        floatingLabelStyle: text.bodySmall!.copyWith(color: palette.primary),
        hintStyle: text.bodyLarge!.copyWith(color: palette.onSurfaceVariant),
        helperStyle: text.bodySmall!.copyWith(color: palette.onSurfaceVariant),
        errorStyle: text.bodySmall!.copyWith(color: palette.error),
      ),
    );
  }
}
