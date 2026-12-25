import 'dart:async';
import 'dart:math' as math;

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/tab_reselect.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_staff_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The signed-in customer's frame: a floating bottom tab bar with the five
/// tabs, or a navigation rail on expanded (tablet / desktop) windows.
/// Branch order matches `MainShellRoute`: home, wishlist, cart,
/// notifications, account.
class MainNavigationShell extends ConsumerWidget {
  /// Index of the Notifications branch, which reloads its list when opened.
  static const notificationsTabIndex = 3;

  /// Index of the Account branch, whose badge counts unread chat messages.
  static const accountTabIndex = 4;

  /// Haptic tick for a tab change. A device without haptics may reject the
  /// call; the tab opens anyway.
  static Future<void> _selectionTick() async {
    try {
      await HapticFeedback.selectionClick();
    } on PlatformException {
      return;
    }
  }

  const MainNavigationShell({
    super.key,
    required this.currentIndex,
    required this.onSelected,
    required this.child,
  });

  final int currentIndex;

  /// Opens a branch; the route decides what a tap on the open tab does.
  final ValueChanged<int> onSelected;

  /// The branch navigators (the go_router navigation shell).
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final cartCount = ref.watch(
      cartProvider.select(
        (cart) => switch (cart.value) {
          final value? => value.count,
          null => 0,
        },
      ),
    );
    final unreadCount = ref.watch(
      notificationsProvider.select(
        (notifications) => switch (notifications.value) {
          final value? => value.unreadCount,
          null => 0,
        },
      ),
    );
    final unreadChats = ref.watch(chatUnreadTotalProvider);
    final items = [
      MainNavigationItem(
        key: AppWidgetKeys.navHomeTab,
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: l10n.navHomeTab,
      ),
      MainNavigationItem(
        key: AppWidgetKeys.navWishlistTab,
        icon: Icons.favorite_border_rounded,
        selectedIcon: Icons.favorite_rounded,
        label: l10n.navWishlistTab,
      ),
      MainNavigationItem(
        key: AppWidgetKeys.navCartTab,
        icon: Icons.shopping_bag_outlined,
        selectedIcon: Icons.shopping_bag_rounded,
        label: l10n.navCartTab,
        count: cartCount,
        countLabel: l10n.itemCount(cartCount),
      ),
      MainNavigationItem(
        key: AppWidgetKeys.navNotificationsTab,
        icon: Icons.notifications_none_rounded,
        selectedIcon: Icons.notifications_rounded,
        label: l10n.navNotificationsTab,
        count: unreadCount,
        countLabel: l10n.navUnreadNotifications(unreadCount),
      ),
      MainNavigationItem(
        key: AppWidgetKeys.navAccountTab,
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
        label: l10n.navAccountTab,
        count: unreadChats,
        countLabel: l10n.chatUnreadCount(unreadChats),
      ),
    ];

    // A message from the tab being left ("Added to cart") would otherwise
    // float over the next tab's bottom actions, such as the cart's checkout.
    void select(int index) {
      ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
      // No live connection: opening Account fetches the unread chat count.
      if (index == accountTabIndex) {
        ref
          ..invalidate(chatUnreadProvider)
          ..invalidate(myShopWorkProvider);
      }
      // New notifications may have arrived since the list loaded; the cached
      // items stay visible while it reloads.
      if (index == notificationsTabIndex) ref.invalidate(notificationsProvider);
      // Tapping the open tab again scrolls its page back to the top.
      if (index == currentIndex) {
        ref.read(tabReselectProvider.notifier).reselect(index);
      } else {
        // A light tick as the circle moves to the new tab.
        unawaited(_selectionTick());
      }
      onSelected(index);
    }

    if (context.isExpanded) {
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              right: false,
              child: NavigationRail(
                selectedIndex: currentIndex,
                onDestinationSelected: select,
                labelType: .all,
                destinations: [
                  for (final item in items)
                    NavigationRailDestination(
                      icon: MainNavigationIcon(key: item.key, icon: item.icon, count: item.count),
                      selectedIcon: MainNavigationIcon(
                        key: item.key,
                        icon: item.selectedIcon,
                        count: item.count,
                      ),
                      label: Text(item.label),
                    ),
                ],
              ),
            ),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(child: child),
          ],
        ),
      );
    }

    final materialL10n = MaterialLocalizations.of(context);
    // What a screen reader says for a tab: "Cart, 2 items, Tab 3 of 5".
    String semanticLabel(int index, MainNavigationItem item) => [
      item.label,
      if (item.count > 0 && item.countLabel != null) item.countLabel!,
      materialL10n.tabLabel(tabIndex: index + 1, tabCount: items.length),
    ].join(', ');

    return MainHideOnScrollScaffold(
      currentIndex: currentIndex,
      body: child,
      tabBar: MainFloatingNavigationBar(
        selectedIndex: currentIndex,
        labels: [for (final item in items) item.label],
        tabs: [
          for (final (index, item) in items.indexed)
            MainNavigationTab(
              key: item.key,
              icon: item.icon,
              selectedIcon: item.selectedIcon,
              label: item.label,
              count: item.count,
              semanticLabel: semanticLabel(index, item),
              selected: index == currentIndex,
              onTap: () => select(index),
            ),
        ],
      ),
    );
  }
}

/// The phone frame: the page runs behind the floating [tabBar], which slides
/// away while the page scrolls down and comes back as soon as it scrolls
/// up, reaches the top, or another tab opens.
///
/// The page keeps the bar's space as bottom padding either way, so nothing
/// jumps when it hides. The bar stays put for screen-reader users and with
/// reduced motion it moves without animating.
@visibleForTesting
class MainHideOnScrollScaffold extends StatefulWidget {
  const MainHideOnScrollScaffold({
    super.key,
    required this.currentIndex,
    required this.body,
    required this.tabBar,
  });

  /// The open tab; a change brings the bar back.
  final int currentIndex;
  final Widget body;
  final Widget tabBar;

  @override
  State<MainHideOnScrollScaffold> createState() => _MainHideOnScrollScaffoldState();
}

class _MainHideOnScrollScaffoldState extends State<MainHideOnScrollScaffold> {
  bool _hidden = false;

  @override
  void didUpdateWidget(MainHideOnScrollScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) _hidden = false;
  }

  bool _onScroll(UserScrollNotification notification) {
    // Only the page's own vertical scrolling: not a horizontal product rail.
    if (notification.metrics.axis != .vertical) return false;
    final hidden = switch (notification.direction) {
      // Content moving up: the shopper is reading on. This arrives as the
      // drag starts, before the list has moved.
      .reverse => true,
      .forward => false,
      // Settled: stay as it was, except back at the top.
      .idle => _hidden && notification.metrics.pixels > notification.metrics.minScrollExtent,
    };
    if (hidden != _hidden) setState(() => _hidden = hidden);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final hidden = _hidden && !MediaQuery.accessibleNavigationOf(context);
    return Scaffold(
      // The tab bar floats over the branch: content scrolls behind it, and
      // the body's bottom padding (MediaQuery) still clears the bar.
      extendBody: true,
      body: NotificationListener<UserScrollNotification>(
        onNotification: _onScroll,
        child: widget.body,
      ),
      bottomNavigationBar: AnimatedSlide(
        offset: hidden ? const Offset(0, 1.2) : .zero,
        duration: MainFloatingNavigationBar.motion(context),
        curve: Curves.easeOutCubic,
        // Its own layer: the page scrolling behind it does not repaint it.
        child: RepaintBoundary(child: widget.tabBar),
      ),
    );
  }
}

/// The phone tab bar: a rounded card in the brand gradient, with a shadow,
/// floating inset from the screen edges above the system navigation area.
/// One surface circle marks the selected tab and slides to the tab tapped;
/// the selected tab draws its icon and label in the theme's primary colour.
@visibleForTesting
class MainFloatingNavigationBar extends StatelessWidget {
  /// Height of the bar itself, without the outer margin: tall enough for
  /// the selected circle to hold the icon and its label.
  static const barHeight = 78.0;

  /// Space between the bar's edge and the selected circle.
  static const inset = 6.0;

  /// Fully rounded ends, following the selected circle's curve.
  static const radius = AppRadius.brPill;

  /// How long the circle takes to slide to a newly selected tab.
  static const slide = Duration(milliseconds: 320);

  /// Key of the sliding selected circle.
  static const indicatorKey = AppWidgetKeys.navSelectedIndicator;

  const MainFloatingNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.labels,
    required this.tabs,
  });

  /// Index into [tabs] of the open tab, where the circle sits.
  final int selectedIndex;

  /// The tabs, shared out evenly across the bar ([MainNavigationTab]s).
  final List<Widget> tabs;

  /// The tabs' labels, in order, measured for [sharedTextScale].
  final List<String> labels;

  /// The largest text scale at which every label, under its icon, fits the
  /// content square of a tab circle [diameter] wide. The bar caps all tabs
  /// at it, so large text shrinks the five tabs alike instead of each
  /// fitting its own label (which left them at different sizes).
  static double sharedTextScale(BuildContext context, List<String> labels, double diameter) {
    final content = diameter - 2 * MainNavigationTab.contentPadding;
    final labelHeightRoom = content - MainNavigationTab.iconSize - MainNavigationTab.labelGap;
    final style = MainNavigationTab.labelStyleOf(context, selected: true);
    final direction = Directionality.of(context);
    // How much the labels must shrink at [scale] to fit; 1 or more fits.
    double fitAt(double scale) {
      double fit = .infinity;
      for (final label in labels) {
        final painter = TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: direction,
          textScaler: .linear(scale),
          maxLines: 1,
        )..layout();
        fit = math.min(fit, math.min(content / painter.width, labelHeightRoom / painter.height));
        painter.dispose();
      }
      return fit;
    }

    // Text does not grow exactly in proportion to its scale (line height
    // rounding), so refine the first estimate until the labels really fit.
    double scale = fitAt(1);
    for (int round = 0; round < 4; round++) {
      final fit = fitAt(scale);
      if (fit >= 1) break;
      scale *= fit;
    }
    return scale;
  }

  /// [slide], or no animation when the system asks for reduced motion.
  static Duration motion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? .zero : slide;

  @override
  Widget build(BuildContext context) {
    final visuals = context.visuals;
    return SafeArea(
      top: false,
      minimum: const .only(bottom: AppSpace.md),
      child: Container(
        height: barHeight,
        margin: const .fromLTRB(AppSpace.lg, 0, AppSpace.lg, AppSpace.sm),
        padding: const .all(inset),
        decoration: BoxDecoration(
          gradient: visuals.brandGradient,
          borderRadius: radius,
          boxShadow: visuals.raisedShadow,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The circle is as wide as the bar is tall, or narrower when five
            // tabs leave less room (small phones), centred on its tab.
            final tabWidth = constraints.maxWidth / tabs.length;
            final diameter = math.min(tabWidth, constraints.maxHeight);
            final textScaleCap = sharedTextScale(context, labels, diameter);
            return MediaQuery.withClampedTextScaling(
              maxScaleFactor: textScaleCap,
              child: Stack(
                children: [
                  AnimatedPositioned(
                    key: indicatorKey,
                    duration: motion(context),
                    curve: Curves.easeOutCubic,
                    left: tabWidth * selectedIndex + (tabWidth - diameter) / 2,
                    top: (constraints.maxHeight - diameter) / 2,
                    width: diameter,
                    height: diameter,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        shape: .circle,
                      ),
                    ),
                  ),
                  Row(children: [for (final tab in tabs) Expanded(child: tab)]),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// One tab of [MainFloatingNavigationBar]: icon over label, white on the
/// gradient, or primary-coloured when [selected] (the bar's circle sits
/// behind it then). The tab's tap area is the same circle, and its content
/// shrinks to stay inside it.
@visibleForTesting
class MainNavigationTab extends StatelessWidget {
  const MainNavigationTab({
    super.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.count,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// Badge count; hidden at zero.
  final int count;

  /// The whole tab as one screen-reader node: label, what the badge counts
  /// and the tab's position, instead of the label and a bare number.
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  /// Space between the tab circle's edge and its content square.
  static const contentPadding = AppSpace.sm;

  /// Icon size; icons do not follow the text scale.
  static const iconSize = 24.0;

  /// Space between the icon and the label.
  static const labelGap = 2.0;

  /// The label's style; [selected] tabs are bolder (and so wider).
  static TextStyle? labelStyleOf(BuildContext context, {required bool selected}) =>
      Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: selected ? .w700 : .w500);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final onBrand = context.visuals.onBrand;
    // Full onBrand: the theme guarantees it 4.5:1 on every gradient stop, and
    // any transparency drops the lightest red under that. The circle and the
    // bolder label tell the selected tab apart.
    final foreground = selected ? scheme.primary : onBrand;
    final labelStyle = labelStyleOf(context, selected: selected);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: Material(
            type: .transparency,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              splashColor: foreground.withValues(alpha: 0.16),
              highlightColor: Colors.transparent,
              child: Padding(
                // Keeps the label's corners inside the circle.
                padding: const .all(contentPadding),
                // The bar caps the text scale so every tab fits alike; this
                // only guards against rounding.
                child: FittedBox(
                  fit: .scaleDown,
                  // The colour follows the circle in and out of the tab.
                  child: TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: foreground),
                    duration: MainFloatingNavigationBar.motion(context),
                    curve: Curves.easeOutCubic,
                    builder: (context, color, _) => Column(
                      mainAxisSize: .min,
                      children: [
                        MainNavigationIcon(
                          icon: selected ? selectedIcon : icon,
                          count: count,
                          color: color,
                          // On the gradient a red badge would blend in.
                          badgeColor: selected ? null : onBrand,
                          badgeTextColor: selected ? null : scheme.primary,
                        ),
                        const SizedBox(height: labelGap),
                        Text(label, maxLines: 1, style: labelStyle?.copyWith(color: color)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One destination of [MainNavigationShell]; [count] shows as a badge when
/// above zero (cart lines, unread notifications, unread chat messages).
class MainNavigationItem {
  const MainNavigationItem({
    required this.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.count = 0,
    this.countLabel,
  });

  final Key key;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int count;

  /// What [count] means, for screen readers ("2 items", "3 unread messages").
  final String? countLabel;
}

@visibleForTesting
class MainNavigationIcon extends StatelessWidget {
  const MainNavigationIcon({
    super.key,
    required this.icon,
    required this.count,
    this.color,
    this.badgeColor,
    this.badgeTextColor,
  });

  final IconData icon;
  final int count;

  /// Icon colour; null keeps the ambient icon theme (the navigation rail).
  final Color? color;

  /// Badge colours; null keeps the theme's error badge.
  final Color? badgeColor;
  final Color? badgeTextColor;

  @override
  Widget build(BuildContext context) {
    return Badge.count(
      count: count,
      isLabelVisible: count > 0,
      backgroundColor: badgeColor,
      textColor: badgeTextColor,
      child: Icon(icon, color: color),
    );
  }
}
