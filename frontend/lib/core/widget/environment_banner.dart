import 'package:material_ui/material_ui.dart';

/// Corner ribbon naming the backend environment of non-production builds.
///
/// Draws over [child] without taking taps. It sits bottom-start because the
/// top corners hold the menu/back button and the last app bar action (cart,
/// share, refresh). A null [label] (production) shows [child] unchanged.
class EnvironmentBanner extends StatelessWidget {
  const EnvironmentBanner({super.key, required this.label, required this.child});

  final String? label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final message = label;
    if (message == null) return child;
    return Banner(
      message: message,
      location: BannerLocation.bottomStart,
      child: child,
    );
  }
}
