import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/cancel_order_dialog.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_staff_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the shop's owner cancel a paid order that is not shipped yet. Staff
/// do not see it: it pays money back. Of several products, only some can be
/// cancelled; the rest still ships.
class ShopCancelButton extends ConsumerWidget {
  const ShopCancelButton({required this.order, super.key});

  final OrderModel order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OrderModel(id: orderId, :status) = order;
    final owner = ref.watch(
      myShopWorkProvider.select((work) => work.hasValue && work.value?.membership == null),
    );
    final updating = ref.watch(
      sellerFulfillmentProvider.select((state) => state.updatingOrderId == orderId),
    );
    if (!owner || (status != 'paid' && status != 'processing')) return const SizedBox.shrink();
    return TextButton(
      key: AppWidgetKeys.shopCancelOrder(orderId),
      onPressed: updating ? null : () => unawaited(_ask(context, ref)),
      child: Text(context.l10n.cancelOrderButton),
    );
  }

  Future<void> _ask(BuildContext context, WidgetRef ref) async {
    final choice = await showDialog<ShopCancelChoice>(
      context: context,
      routeSettings: const RouteSettings(name: 'shop-cancel-order'),
      builder: (_) => ShopCancelDialog(items: order.items),
    );
    if (choice == null || !context.mounted) return;
    await ref
        .read(sellerFulfillmentProvider.notifier)
        .cancel(order.id, choice.reason, items: choice.items);
  }
}

/// Why a shop cancels, and which lines; no lines mean the whole order.
typedef ShopCancelChoice = ({OrderCancelReason reason, List<OrderItemModel> items});

/// Says what cancelling does and asks for the lines and the reason, which the
/// customer sees.
@visibleForTesting
class ShopCancelDialog extends StatefulWidget {
  const ShopCancelDialog({required this.items, super.key});

  final List<OrderItemModel> items;

  @override
  State<ShopCancelDialog> createState() => _ShopCancelDialogState();
}

class _ShopCancelDialogState extends State<ShopCancelDialog> {
  OrderCancelReason? _reason;
  late final Set<OrderItemModel> _chosen = {...widget.items};

  bool get _all => _chosen.length == widget.items.length;

  void _done() {
    final choice = (reason: _reason!, items: _all ? const <OrderItemModel>[] : _chosen.toList());
    Navigator.pop<ShopCancelChoice>(context, choice);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.cancelOrderConfirmTitle),
      content: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          if (widget.items.length > 1) ...[
            Text(l10n.shopCancelWhich, style: Theme.of(context).textTheme.titleSmall),
            for (final (index, item) in widget.items.indexed)
              CheckboxListTile(
                key: AppWidgetKeys.shopCancelLine(index),
                contentPadding: .zero,
                controlAffinity: .leading,
                value: _chosen.contains(item),
                onChanged: (on) =>
                    setState(() => on ?? false ? _chosen.add(item) : _chosen.remove(item)),
                title: Text(item.name),
                subtitle: Text(
                  item.variantName.isEmpty
                      ? '× ${item.quantity}'
                      : '${item.variantName} × ${item.quantity}',
                ),
              ),
            AppSpace.gapMd,
          ],
          Text(_all ? l10n.shopCancelBody : l10n.shopCancelSomeBody),
          AppSpace.gapMd,
          Text(l10n.shopCancelQuestion, style: Theme.of(context).textTheme.titleSmall),
          RadioGroup<OrderCancelReason>(
            groupValue: _reason,
            onChanged: (reason) => setState(() => _reason = reason),
            child: Column(
              children: [
                for (final reason in OrderCancelReason.shopChoices)
                  RadioListTile<OrderCancelReason>(
                    key: AppWidgetKeys.orderCancelReason(reason.name),
                    contentPadding: .zero,
                    value: reason,
                    title: Text(cancelReasonLabel(l10n, reason)),
                  ),
              ],
            ),
          ),
          if (_reason == .outOfStock) Text(l10n.shopCancelStockHint),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancelOrderKeep)),
        FilledButton(
          key: AppWidgetKeys.orderCancelConfirmButton,
          style: context.visuals.dangerButtonStyle,
          onPressed: _reason == null || _chosen.isEmpty && !_all ? null : _done,
          child: Text(l10n.shopCancelConfirm),
        ),
      ],
    );
  }
}
