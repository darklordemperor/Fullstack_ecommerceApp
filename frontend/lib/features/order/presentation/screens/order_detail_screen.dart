import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/buy_again_button.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/change_order_address_button.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/checkout_reservation_status_card.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/customer_note_tile.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/order_receipt_button.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/order_received_button.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/order_timeline_card.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/unpaid_order_actions_card.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:ecommerce_frontend/features/returns/presentation/providers/return_provider.dart';
import 'package:ecommerce_frontend/features/returns/presentation/widgets/return_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(customerOrderProvider(id));
    final submitting = ref.watch(
      growthMutationProvider.select((state) => state.isRunning(.refund)),
    );
    final moneyLocale = ref.watch(moneyLocaleProvider);
    ref.listen(growthMutationProvider.select((state) => state.errorSerialFor(.refund)), (
      previous,
      next,
    ) {
      if (next <= (previous ?? 0)) return;
      final error = ref.read(growthMutationProvider).errorFor(.refund);
      ref
          .read(appMessengerProvider)
          .show(context, friendlyError(error ?? StateError('Request failed'), context.l10n));
    });

    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(onNothingToPop: () => const OrdersRoute().go(context)),
        title: Text(context.l10n.orderDetails),
      ),
      body: ResponsiveCenter(
        child: order.when(
          loading: () => const AppSkeletonDetail(),
          error: (error, _) => AppErrorState(
            message: friendlyError(error, context.l10n),
            onRetry: () => ref.invalidate(customerOrderProvider(id)),
          ),
          data: (value) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(customerOrderProvider(id));
              await ref.read(customerOrderProvider(id).future);
            },
            child: AppSectionedList(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpace.md),
              leading: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.md),
                    child: Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.local_shipping_outlined),
                            AppSpace.gapSm,
                            Expanded(child: Text(orderStatusLabel(context, value.status))),
                          ],
                        ),
                        AppSpace.gapSm,
                        if (value.shippingRecipient.isNotEmpty)
                          Text(
                            [
                              context.l10n.orderShipToName(value.shippingRecipient),
                              if (value.shippingPhone.isNotEmpty) value.shippingPhone,
                            ].join(' · '),
                            style: const TextStyle(fontWeight: .w700),
                          ),
                        Text(value.deliveryAddress),
                        if (value.status == 'pending_payment' || value.status == 'paid')
                          ChangeOrderAddressButton(orderId: id),
                        if (value.sellerName.isNotEmpty)
                          TextButton(
                            onPressed: value.sellerId.isEmpty
                                ? null
                                : () =>
                                      SellerProfileRoute(seller: value.sellerId)
                                          .push<void>(context),
                            child: Text(value.sellerName),
                          ),
                      ],
                    ),
                  ),
                ),
                Card(
                  child: ListTile(
                    leading: Icon(
                      value.paymentStatus == 'paid'
                          ? Icons.verified_outlined
                          : Icons.payments_outlined,
                    ),
                    title: Text(paymentStatusLabel(context, value.paymentStatus)),
                    subtitle: Text(
                      value.paymentStatus == 'pending'
                          ? context.l10n.thisPageRefreshesWhilePaymentConfirmation
                          : context.l10n.pullDownAtAnyTimeTo,
                    ),
                  ),
                ),
                if (value.status == 'pending_payment' && value.paymentStatus == 'pending')
                  UnpaidOrderActionsCard(orderId: id),
                OrderTimelineCard(orderId: id),
                if (value.status == 'shipped') OrderReceivedButton(orderId: id),
                CheckoutReservationStatusCard(orderId: id),
                AppSpace.gapSm,
              ],
              itemCount: value.items.length,
              itemBuilder: (context, index) {
                final item = value.items[index];
                return Card(
                  key: AppWidgetKeys.orderLine(id, index),
                  child: AppLineItemTile(
                    image: item.image,
                    name: item.name,
                    meta: [
                      if (item.variantName.isNotEmpty) item.variantName,
                      if (item.variantSku.isNotEmpty) item.variantSku,
                      if (item.bundleDiscountSatang > 0)
                        context.l10n.bundleLineDiscount(
                          (item.bundleDiscountSatang / 100).asCurrency(moneyLocale),
                        ),
                    ].join(' • '),
                    price: (item.priceSatang / 100).asCurrency(moneyLocale),
                    quantity: item.quantity,
                  ),
                );
              },
              trailing: [
                AppSpace.gapSm,
                Card(
                  child: Column(
                    children: [
                      if (value.discountSatang > 0 || value.shippingCostSatang > 0) ...[
                        ListTile(
                          title: Text(context.l10n.subtotal),
                          trailing: Text((value.subtotalSatang / 100).asCurrency(moneyLocale)),
                        ),
                      ],
                      if (value.shippingCostSatang > 0)
                        ListTile(
                          key: AppWidgetKeys.orderShippingRow,
                          title: Text(context.l10n.shippingLabel),
                          trailing: Text((value.shippingCostSatang / 100).asCurrency(moneyLocale)),
                        ),
                      if (value.discountSatang > value.pointsDiscountSatang) ...[
                        ListTile(
                          title: Text(
                            value.couponCode.isEmpty
                                ? context.l10n.promotionDiscount
                                : context.l10n.promotionWithCode(value.couponCode),
                          ),
                          trailing: Text(
                            '-${((value.discountSatang - value.pointsDiscountSatang) / 100).asCurrency(moneyLocale)}',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: .w900,
                            ),
                          ),
                        ),
                      ],
                      if (value.pointsDiscountSatang > 0)
                        ListTile(
                          title: Text(context.l10n.pointsTitle),
                          trailing: Text(
                            '-${(value.pointsDiscountSatang / 100).asCurrency(moneyLocale)}',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: .w900,
                            ),
                          ),
                        ),
                      if (value.discountSatang > 0 || value.shippingCostSatang > 0)
                        const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.lg,
                          vertical: AppSpace.md,
                        ),
                        child: AppTotalRow(
                          label: context.l10n.total,
                          amount: value.totalBaht.asCurrency(moneyLocale),
                        ),
                      ),
                      if (value.refundedSatang > 0 && value.status != 'refunded')
                        Padding(
                          padding: const EdgeInsets.only(
                            left: AppSpace.lg,
                            right: AppSpace.lg,
                            bottom: AppSpace.md,
                          ),
                          child: Text(
                            context.l10n.orderPartlyRefunded(
                              (value.refundedSatang / 100).asCurrency(moneyLocale),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (value.paymentStatus != 'pending') ...[
                  AppSpace.gapSm,
                  BuyAgainButton(orderId: value.id),
                ],
                if (value.hasReceipt) ...[AppSpace.gapSm, OrderReceiptButton(orderId: value.id)],
                if (value.customerNote.isNotEmpty)
                  Card(child: CustomerNoteTile(note: value.customerNote)),
                if (value.trackingNumber?.isNotEmpty == true)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.pin_drop_outlined),
                      title: Text(value.trackingCarrier ?? ''),
                      subtitle: Text(value.trackingNumber!),
                    ),
                  ),
                if (value.status == 'delivered') ...[
                  AppSpace.gapSm,
                  OutlinedButton.icon(
                    onPressed: submitting ? null : () => _requestRefund(context, ref, value.id),
                    icon: const Icon(Icons.currency_exchange_rounded),
                    label: Text(context.l10n.requestRefund),
                  ),
                ],
                if (value.status == 'delivered' &&
                    value.paymentStatus == 'paid' &&
                    value.deliveredAt != null &&
                    DateTimeX.nowLocal().difference(value.deliveredAt!) <= ReturnLimits.window) ...[
                  AppSpace.gapSm,
                  OutlinedButton.icon(
                    key: AppWidgetKeys.orderReturnButton,
                    onPressed: () => _requestReturn(context, ref, value),
                    icon: const Icon(Icons.assignment_return_outlined),
                    label: Text(context.l10n.returnOrExchange),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _requestRefund(BuildContext context, WidgetRef ref, String orderId) async {
    final reason = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'request-order-refund'),
      builder: (_) => const RefundReasonDialog(),
    );
    if (reason == null) return;
    await ref.read(growthMutationProvider.notifier).createRefundRequest(orderId, reason);
    if (!context.mounted) return;
    ref.read(appMessengerProvider).show(context, context.l10n.refundRequestSubmitted);
  }

  /// Asks for a refund or an exchange of the whole order, then opens the
  /// customer's returns where the next step shows.
  Future<void> _requestReturn(BuildContext context, WidgetRef ref, OrderModel order) async {
    final draft = await ReturnRequestDialog.show(context, order.id);
    if (draft == null || !context.mounted) return;
    final sent = await ref.read(returnActionsProvider.notifier).request(order.id, draft);
    if (!context.mounted) return;
    if (!sent) {
      final error = ref.read(returnActionsProvider).error;
      ref.read(appMessengerProvider).show(context, friendlyError(error ?? '', context.l10n));
      return;
    }
    ref.read(appMessengerProvider).show(context, context.l10n.returnRequestedMessage);
    await const ReturnsRoute().push<void>(context);
  }
}

@visibleForTesting
class RefundReasonDialog extends StatefulWidget {
  const RefundReasonDialog({super.key});

  @override
  State<RefundReasonDialog> createState() => _RefundReasonDialogState();
}

class _RefundReasonDialogState extends State<RefundReasonDialog> {
  final formKey = GlobalKey<FormState>();
  final reason = TextEditingController();

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.requestRefund),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: reason,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: 1000,
          decoration: InputDecoration(
            labelText: context.l10n.returnReasonLabel,
            helperText: context.l10n.refundReviewNote,
          ),
          validator: (value) =>
              (value?.trim().length ?? 0) < 20 ? 'Use at least 20 characters.' : null,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.cancel)),
        FilledButton(
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(context, reason.text.trim());
          },
          child: Text(context.l10n.submitRequest),
        ),
      ],
    );
  }
}
