import 'package:ecommerce_frontend/core/theme/app_visuals.dart';
import 'package:material_ui/material_ui.dart';

extension ThemeVisualsContext on BuildContext {
  /// The app's gradients and shadows. A theme without the extension (a bare
  /// `MaterialApp` in a widget test) gets the defaults for its brightness.
  AppVisuals get visuals {
    final theme = Theme.of(this);
    if (theme.extension<AppVisuals>() case final visuals?) return visuals;
    return theme.brightness == Brightness.dark ? AppVisuals.dark : AppVisuals.light;
  }
}
