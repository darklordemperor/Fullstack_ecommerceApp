import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tab_reselect.g.dart';

/// A tap on the tab that is already open, numbered so tapping the same tab
/// twice is two events.
@immutable
class TabReselection {
  const TabReselection({required this.tab, required this.serial});

  /// Branch index of the tapped tab (`MainNavigationShell` order).
  final int tab;

  /// Increases with every reselection.
  final int serial;

  @override
  bool operator ==(Object other) =>
      other is TabReselection && other.tab == tab && other.serial == serial;

  @override
  int get hashCode => Object.hash(tab, serial);
}

/// The latest reselection of an open tab; null until the first one.
@Riverpod(keepAlive: true)
class TabReselect extends _$TabReselect {
  @override
  TabReselection? build() => null;

  /// Records a tap on [tab] while it is already open.
  void reselect(int tab) => state = TabReselection(tab: tab, serial: (state?.serial ?? 0) + 1);
}

/// Scrolls a tab's page back to the top when its open tab is tapped again.
///
/// Wraps the page inside its route, where [PrimaryScrollController] is the
/// route's own controller: the page's main vertical list attaches to it on
/// phones without any controller of its own.
///
/// A tab nobody sees takes no part in photo transitions: the same product may be
/// on two tabs, and a page opened from one must not fly the photo of the other.
class ScrollToTopOnReselect extends ConsumerWidget {
  const ScrollToTopOnReselect({super.key, required this.tab, required this.child});

  /// Branch index this page belongs to.
  final int tab;
  final Widget child;

  static const duration = Duration(milliseconds: 350);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(tabReselectProvider, (_, next) {
      if (next?.tab != tab) return;
      final controller = PrimaryScrollController.maybeOf(context);
      if (controller == null) return;
      // Wishlist's two tab pages both attach; bring each back to the top.
      for (final position in controller.positions) {
        if (position.pixels > position.minScrollExtent) {
          unawaited(
            position.animateTo(
              position.minScrollExtent,
              duration: duration,
              curve: Curves.easeOutCubic,
            ),
          );
        }
      }
    });
    return HeroMode(enabled: TickerMode.valuesOf(context).enabled, child: child);
  }
}
