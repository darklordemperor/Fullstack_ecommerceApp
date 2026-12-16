import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/tab_reselect.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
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
      if (index == accountTabIndex) ref.invalidate(chatUnreadProvider);
      // New notifications may have arrived since the list loaded; the cached
      // items stay visible while it reloads.
      if (index == notificationsTabIndex) ref.invalidate(notificationsProvider);
      // Tapping the open tab again scrolls its page back to the top.
      if (index == currentIndex) ref.read(tabReselectProvider.notifier).reselect(index);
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

    return Scaffold(
      // The tab bar floats over the branch: content scrolls behind it, and
      // the body's bottom padding (MediaQuery) still clears the bar.
      extendBody: true,
      body: child,
      bottomNavigationBar: MainFloatingNavigationBar(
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

/// The phone tab bar: a rounded card in the brand gradient, with a shadow,
/// floating inset from the screen edges above the system navigation area.
/// The selected tab sits in a pill that covers its icon and label, both in
/// the theme's primary colour.
@visibleForTesting
class MainFloatingNavigationBar extends StatelessWidget {
  /// Height of the bar itself, without the outer margin: tall enough for
  /// the selected circle to hold the icon and its label.
  static const barHeight = 78.0;

  /// Space between the bar's edge and the selected circle.
  static const inset = 6.0;

  /// Fully rounded ends, following the selected circle's curve.
  static const radius = AppRadius.brPill;

  const MainFloatingNavigationBar({super.key, required this.tabs});

  /// The tabs, shared out evenly across the bar ([MainNavigationTab]s).
  final List<Widget> tabs;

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
        child: Row(children: [for (final tab in tabs) Expanded(child: tab)]),
      ),
    );
  }
}

/// One tab of [MainFloatingNavigationBar]: icon over label, white on the
/// gradient, or primary-coloured inside a surface circle when [selected].
/// The circle is as wide as the bar is tall, or narrower when five tabs
/// leave less room (small phones); the content shrinks to stay inside it.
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final onBrand = context.visuals.onBrand;
    // Full onBrand: the theme guarantees it 4.5:1 on every gradient stop, and
    // any transparency drops the lightest red under that. The circle and the
    // bolder label tell the selected tab apart.
    final foreground = selected ? scheme.primary : onBrand;
    final labelStyle = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: foreground, fontWeight: selected ? .w700 : .w500);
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
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: selected ? scheme.surface : Colors.transparent,
              shape: .circle,
            ),
            child: Material(
              type: .transparency,
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                splashColor: foreground.withValues(alpha: 0.16),
                highlightColor: Colors.transparent,
                child: Padding(
                  // Keeps the label's corners inside the circle.
                  padding: const .all(AppSpace.sm),
                  // Large text (200% Thai) shrinks to fit instead of overflowing.
                  child: FittedBox(
                    fit: .scaleDown,
                    child: Column(
                      mainAxisSize: .min,
                      children: [
                        MainNavigationIcon(
                          icon: selected ? selectedIcon : icon,
                          count: count,
                          color: foreground,
                          // On the gradient a red badge would blend in.
                          badgeColor: selected ? null : onBrand,
                          badgeTextColor: selected ? null : scheme.primary,
                        ),
                        const SizedBox(height: 2),
                        Text(label, maxLines: 1, style: labelStyle),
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
