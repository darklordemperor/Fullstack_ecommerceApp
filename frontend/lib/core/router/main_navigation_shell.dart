import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The signed-in customer's frame: a bottom navigation bar with the five
/// tabs, or a navigation rail on expanded (tablet / desktop) windows.
/// Branch order matches `MainShellRoute`: home, wishlist, cart,
/// notifications, account.
class MainNavigationShell extends ConsumerWidget {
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
      ),
      MainNavigationItem(
        key: AppWidgetKeys.navNotificationsTab,
        icon: Icons.notifications_none_rounded,
        selectedIcon: Icons.notifications_rounded,
        label: l10n.navNotificationsTab,
        count: unreadCount,
      ),
      MainNavigationItem(
        key: AppWidgetKeys.navAccountTab,
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
        label: l10n.navAccountTab,
        count: unreadChats,
      ),
    ];

    // A message from the tab being left ("Added to cart") would otherwise
    // float over the next tab's bottom actions, such as the cart's checkout.
    void select(int index) {
      ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
      // No live connection: opening Account fetches the unread chat count.
      if (index == accountTabIndex) ref.invalidate(chatUnreadProvider);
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
                labelType: NavigationRailLabelType.all,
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

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: select,
        destinations: [
          for (final item in items)
            NavigationDestination(
              key: item.key,
              icon: MainNavigationIcon(icon: item.icon, count: item.count),
              selectedIcon: MainNavigationIcon(icon: item.selectedIcon, count: item.count),
              label: item.label,
            ),
        ],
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
  });

  final Key key;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int count;
}

@visibleForTesting
class MainNavigationIcon extends StatelessWidget {
  const MainNavigationIcon({super.key, required this.icon, required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Badge.count(count: count, isLabelVisible: count > 0, child: Icon(icon));
  }
}
