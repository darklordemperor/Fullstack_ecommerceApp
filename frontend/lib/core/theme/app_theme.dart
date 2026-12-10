import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/theme/app_visuals.dart';
import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const primary = Color(0xFFB9382D);
  static const primaryDark = Color(0xFF962B24);
  static const background = Color(0xFFF7F8FA);
  static const card = Color(0xFFFFFFFF);
  static const accent = Color(0xFF007878);
  static const text = Color(0xFF151922);
  static const subtext = Color(0xFF6B7280);
  static const line = Color(0xFFE7EAF0);
  static const shadow = Color(0x339C1F4F);

  /// Paints [gradient] behind enabled filled/elevated buttons and lifts them
  /// with a tinted shadow. The solid background stays underneath as the
  /// disabled look and as the colour contrast is checked against.
  static ButtonStyle gradientButton(
    ButtonStyle base,
    LinearGradient gradient,
    Color shadowColor,
  ) {
    return base.copyWith(
      elevation: WidgetStateProperty.resolveWith(
        (states) => switch (states) {
          _ when states.contains(WidgetState.disabled) => 0,
          _ when states.contains(WidgetState.pressed) => 1,
          _ => 4,
        },
      ),
      shadowColor: WidgetStatePropertyAll(shadowColor),
      backgroundBuilder: (context, states, child) => DecoratedBox(
        decoration: states.contains(WidgetState.disabled)
            ? const BoxDecoration()
            : BoxDecoration(gradient: gradient, borderRadius: AppRadius.brMd),
        child: child,
      ),
    );
  }

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: accent,
      surface: card,
      onSurface: text,
      onSurfaceVariant: subtext,
    );
    final baseTextTheme = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
    ).textTheme;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      visualDensity: VisualDensity.standard,
      extensions: const [AppVisuals.light],
      textTheme: baseTextTheme
          .copyWith(
            headlineLarge: baseTextTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.06,
            ),
            headlineMedium: baseTextTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.08,
            ),
            headlineSmall: baseTextTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.12,
            ),
            titleLarge: baseTextTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
            titleMedium: baseTextTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            bodyMedium: baseTextTheme.bodyMedium?.copyWith(height: 1.35),
          )
          .apply(
            bodyColor: text,
            displayColor: text,
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 3,
        shadowColor: shadow,
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: const CardThemeData(
        color: card,
        // Tinted depth instead of a flat outline on the page background.
        elevation: 3,
        surfaceTintColor: Colors.transparent,
        shadowColor: shadow,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brXl,
          side: BorderSide(color: Color(0xFFF1EEF2)),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: AppRadius.brLg,
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.brLg,
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.brLg,
          borderSide: BorderSide(color: primary, width: 2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: primary.withValues(alpha: .16),
        elevation: 1,
        pressElevation: 3,
        shadowColor: shadow,
        selectedShadowColor: shadow,
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected) ? primary : line,
          ),
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.brLg),
        labelStyle: const TextStyle(
          color: subtext,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        secondaryLabelStyle: const TextStyle(
          color: primaryDark,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: gradientButton(
          ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
            minimumSize: const Size(0, 52),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
          ),
          AppVisuals.light.brandGradient,
          primary.withValues(alpha: .45),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: gradientButton(
          FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
            minimumSize: const Size(0, 48),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
          ),
          AppVisuals.light.brandGradient,
          primary.withValues(alpha: .45),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: const BorderSide(color: line),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
          minimumSize: const Size(0, 48),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 6,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: text,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.brSm),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
      primary: const Color(0xFFFFB4AA),
      secondary: accent,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0F1218),
      extensions: const [AppVisuals.dark],
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0F1218),
        foregroundColor: Colors.white,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 3,
        shadowColor: Colors.black,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.brXl),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(borderRadius: AppRadius.brLg),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.brLg,
          borderSide: BorderSide(color: primary, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: gradientButton(
          ElevatedButton.styleFrom(
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            minimumSize: const Size(0, 48),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
          ),
          AppVisuals.dark.brandGradient,
          Colors.black,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: gradientButton(
          FilledButton.styleFrom(
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            minimumSize: const Size(0, 48),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
          ),
          AppVisuals.dark.brandGradient,
          Colors.black,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
    );
  }
}
