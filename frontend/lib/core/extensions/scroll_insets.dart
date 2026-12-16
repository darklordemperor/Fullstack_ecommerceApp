import 'package:flutter/widgets.dart';

/// Bottom space for scroll views that sit under the floating tab bar.
///
/// The main shell lets its pages run behind the tab bar and reports the bar
/// as bottom padding in [MediaQuery]. A `ListView` or `GridView` adds that
/// padding by itself only when it has no `padding` of its own, and a
/// `CustomScrollView` never does; these add it back.
extension ScrollInsets on BuildContext {
  /// Space the floating tab bar (or the system bar outside the shell)
  /// covers at the bottom of the page.
  double get bottomInset => MediaQuery.paddingOf(this).bottom;

  /// [padding] with [bottomInset] added to its bottom edge, so the last
  /// item scrolls clear of the tab bar.
  EdgeInsets clearBottomInset(EdgeInsets padding) =>
      padding.copyWith(bottom: padding.bottom + bottomInset);
}
