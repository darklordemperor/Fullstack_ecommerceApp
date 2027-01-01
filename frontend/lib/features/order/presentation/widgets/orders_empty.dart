import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// No orders at all, or none that match the search and status.
class OrdersEmpty extends ConsumerWidget {
  const OrdersEmpty({required this.side, super.key});

  final OrderListSide side;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final filter = orderListFilterProvider(side);
    if (ref.watch(filter.select((state) => state.isEmpty))) {
      return AppEmptyState(
        icon: Icons.receipt_long_outlined,
        title: l10n.noOrdersYet,
        message: switch (side) {
          .customer => l10n.placedOrdersWillAppearHerePull,
          .shop => l10n.ordersFromCustomersWillAppearHere,
        },
      );
    }
    return Column(
      children: [
        AppEmptyState(
          icon: Icons.search_off_rounded,
          title: l10n.ordersNoMatch,
          message: l10n.ordersNoMatchMessage,
        ),
        TextButton(
          onPressed: () => ref.read(filter.notifier).clear(),
          child: Text(l10n.ordersShowAll),
        ),
      ],
    );
  }
}
