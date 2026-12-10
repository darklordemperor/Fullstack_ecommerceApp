import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:material_ui/material_ui.dart';

/// Gradients and shadows beyond what [ColorScheme] can express.
///
/// Registered on both themes as a [ThemeExtension]; widgets read it through
/// `context.visuals` (`core/extensions/theme_context.dart`). Every gradient a
/// label sits on keeps 4.5:1 contrast with that label at both ends, so text
/// stays readable wherever the gradient lands.
@immutable
class AppVisuals extends ThemeExtension<AppVisuals> {
  const AppVisuals({
    required this.brandGradient,
    required this.accentGradient,
    required this.heroGradient,
    required this.onBrand,
    required this.cardShadow,
    required this.raisedShadow,
    required this.dangerGradient,
    required this.onDanger,
  });

  /// Primary actions, headers and selected states: warm red into berry.
  final LinearGradient brandGradient;

  /// Secondary highlights such as category badges: teal into ocean blue.
  final LinearGradient accentGradient;

  /// Soft tinted panel behind page intros; body text sits on it.
  final LinearGradient heroGradient;

  /// Text and icons drawn on [brandGradient] or [accentGradient].
  final Color onBrand;

  /// Resting depth for panels and badges.
  final List<BoxShadow> cardShadow;

  /// Lifted depth for primary controls and highlighted surfaces.
  final List<BoxShadow> raisedShadow;

  /// Destructive confirmations (delete, cancel, ban), never a primary action.
  final LinearGradient dangerGradient;

  /// Text and icons drawn on [dangerGradient].
  final Color onDanger;

  /// A filled button in [dangerGradient]. The theme paints every filled
  /// button in the brand gradient, which a plain red background colour
  /// cannot override. Disabled buttons keep the theme's look.
  ButtonStyle get dangerButtonStyle => ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? null : onDanger,
        ),
        shadowColor: WidgetStatePropertyAll(dangerGradient.colors.last),
        backgroundBuilder: (context, states, child) => DecoratedBox(
          decoration: states.contains(WidgetState.disabled)
              ? const BoxDecoration()
              : BoxDecoration(gradient: dangerGradient, borderRadius: AppRadius.brMd),
          child: child,
        ),
      );

  static const light = AppVisuals(
    brandGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFD23C2B), Color(0xFFB9382D), Color(0xFF9C1F4F)],
    ),
    accentGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF007878), Color(0xFF0B5E8E)],
    ),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFDECE8), Color(0xFFFFF6EC), Color(0xFFE6F5F3)],
    ),
    onBrand: Color(0xFFFFFFFF),
    cardShadow: [
      BoxShadow(color: Color(0x1A9C1F4F), blurRadius: 24, offset: Offset(0, 10)),
      BoxShadow(color: Color(0x0D000000), blurRadius: 6, offset: Offset(0, 2)),
    ],
    raisedShadow: [
      BoxShadow(color: Color(0x40B9382D), blurRadius: 18, offset: Offset(0, 8)),
    ],
    dangerGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFD92D20), Color(0xFFB42318), Color(0xFF912018)],
    ),
    onDanger: Color(0xFFFFFFFF),
  );

  static const dark = AppVisuals(
    brandGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFB4AA), Color(0xFFFF9EB8)],
    ),
    accentGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF7FD8CF), Color(0xFF8EC5FF)],
    ),
    heroGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF2A1A1E), Color(0xFF1A1F2A), Color(0xFF13262A)],
    ),
    onBrand: Color(0xFF3B0A10),
    cardShadow: [
      BoxShadow(color: Color(0x66000000), blurRadius: 20, offset: Offset(0, 8)),
    ],
    raisedShadow: [
      BoxShadow(color: Color(0x4DFF9EB8), blurRadius: 18, offset: Offset(0, 8)),
    ],
    dangerGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFB4AB), Color(0xFFFF8A80)],
    ),
    onDanger: Color(0xFF410002),
  );

  @override
  AppVisuals copyWith({
    LinearGradient? brandGradient,
    LinearGradient? accentGradient,
    LinearGradient? heroGradient,
    Color? onBrand,
    List<BoxShadow>? cardShadow,
    List<BoxShadow>? raisedShadow,
    LinearGradient? dangerGradient,
    Color? onDanger,
  }) {
    return AppVisuals(
      brandGradient: brandGradient ?? this.brandGradient,
      accentGradient: accentGradient ?? this.accentGradient,
      heroGradient: heroGradient ?? this.heroGradient,
      onBrand: onBrand ?? this.onBrand,
      cardShadow: cardShadow ?? this.cardShadow,
      raisedShadow: raisedShadow ?? this.raisedShadow,
      dangerGradient: dangerGradient ?? this.dangerGradient,
      onDanger: onDanger ?? this.onDanger,
    );
  }

  @override
  AppVisuals lerp(covariant AppVisuals? other, double t) {
    if (other == null) return this;
    return AppVisuals(
      brandGradient: LinearGradient.lerp(brandGradient, other.brandGradient, t) ?? brandGradient,
      accentGradient:
          LinearGradient.lerp(accentGradient, other.accentGradient, t) ?? accentGradient,
      heroGradient: LinearGradient.lerp(heroGradient, other.heroGradient, t) ?? heroGradient,
      onBrand: Color.lerp(onBrand, other.onBrand, t) ?? onBrand,
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t) ?? cardShadow,
      raisedShadow: BoxShadow.lerpList(raisedShadow, other.raisedShadow, t) ?? raisedShadow,
      dangerGradient:
          LinearGradient.lerp(dangerGradient, other.dangerGradient, t) ?? dangerGradient,
      onDanger: Color.lerp(onDanger, other.onDanger, t) ?? onDanger,
    );
  }
}
