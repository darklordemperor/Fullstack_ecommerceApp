import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/checkout_reservation_status_card.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/unpaid_order_actions_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(customerOrderProvider(id));
    final submitting = ref.watch(
      growthMutationProvider.select(
        (state) => state.isRunning(GrowthOperation.refund),
      ),
    );
    final money = NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F');
    ref.listen(
      growthMutationProvider.select(
        (state) => state.errorSerialFor(GrowthOperation.refund),
      ),
      (previous, next) {
        if (next <= (previous ?? 0)) return;
        final error = ref.read(growthMutationProvider).errorFor(GrowthOperation.refund);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(error ?? StateError('Request failed'))),
          ),
        );
      },
    );

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/orders'),
        title: Text(tr(ref, 'Order Details', 'รายละเอียดคำสั่งซื้อ')),
      ),
      body: ResponsiveCenter(
        child: order.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(customerOrderProvider(id)),
          ),
          data: (value) => RefreshIndicator(
            onRefresh: () => ref.refresh(customerOrderProvider(id).future).then((_) {}),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpace.md),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.local_shipping_outlined),
                            AppSpace.gapSm,
                            Expanded(child: Text(orderStatusLabel(ref, value.status))),
                          ],
                        ),
                        AppSpace.gapSm,
                        if (value.shippingRecipient.isNotEmpty)
                          Text(
                            [
                              '${context.l10n.orderShipTo}: ${value.shippingRecipient}',
                              if (value.shippingPhone.isNotEmpty) value.shippingPhone,
                            ].join(' · '),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        Text(value.deliveryAddress),
                        if (value.sellerName.isNotEmpty)
                          TextButton(
                            onPressed: value.sellerId.isEmpty
                                ? null
                                : () =>
                                    SellerProfileRoute(seller: value.sellerId).push<void>(context),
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
                    title: Text(paymentStatusLabel(ref, value.paymentStatus)),
                    subtitle: Text(
                      value.paymentStatus == 'pending'
                          ? tr(
                              ref,
                              'This page refreshes while payment confirmation is pending.',
                              'หน้านี้จะรีเฟรชระหว่างรอยืนยันการชำระเงิน',
                            )
                          : tr(
                              ref,
                              'Pull down at any time to refresh this order.',
                              'ลากลงเพื่ออัปเดตคำสั่งซื้อนี้ได้ตลอดเวลา',
                            ),
                    ),
                  ),
                ),
                if (value.status == 'pending_payment' && value.paymentStatus == 'pending')
                  UnpaidOrderActionsCard(orderId: id),
                CheckoutReservationStatusCard(orderId: id),
                AppSpace.gapSm,
                for (final (index, item) in value.items.indexed)
                  Card(
                    key: AppWidgetKeys.orderLine(id, index),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: AppProductImage(image: item.image, width: 56, height: 56),
                              ),
                              AppSpace.gapSm,
                              Expanded(child: Text(item.name)),
                            ],
                          ),
                          AppSpace.gapSm,
                          Text(
                            [
                              if (item.variantName.isNotEmpty) item.variantName,
                              if (item.variantSku.isNotEmpty) item.variantSku,
                              'x${item.quantity}',
                            ].join(' • '),
                          ),
                          Text(money.format(item.priceSatang / 100)),
                        ],
                      ),
                    ),
                  ),
                AppSpace.gapSm,
                Card(
                  child: Column(
                    children: [
                      if (value.discountSatang > 0) ...[
                        ListTile(
                          title: const Text('Subtotal'),
                          trailing: Text(money.format(value.subtotalSatang / 100)),
                        ),
                        ListTile(
                          title: Text(
                            value.couponCode.isEmpty
                                ? 'Promotion discount'
                                : 'Promotion (${value.couponCode})',
                          ),
                          trailing: Text(
                            '-${money.format(value.discountSatang / 100)}',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                      ],
                      ListTile(
                        title: Text(tr(ref, 'Total', 'รวมทั้งหมด')),
                        trailing: Text(
                          money.format(value.totalBaht),
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                ),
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
                    label: Text(tr(ref, 'Request refund', 'ขอคืนเงิน')),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _requestRefund(
    BuildContext context,
    WidgetRef ref,
    String orderId,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'request-order-refund'),
      builder: (_) => const _RefundReasonDialog(),
    );
    if (reason == null) return;
    await ref.read(growthMutationProvider.notifier).createRefundRequest(orderId, reason);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr(ref, 'Refund request submitted', 'ส่งคำขอคืนเงินแล้ว'),
        ),
      ),
    );
  }
}

class _RefundReasonDialog extends StatefulWidget {
  const _RefundReasonDialog();

  @override
  State<_RefundReasonDialog> createState() => _RefundReasonDialogState();
}

class _RefundReasonDialogState extends State<_RefundReasonDialog> {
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
      title: const Text('Request refund'),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: reason,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: 1000,
          decoration: const InputDecoration(
            labelText: 'Reason',
            helperText: 'Refunds are reviewed before provider processing.',
          ),
          validator: (value) =>
              (value?.trim().length ?? 0) < 20 ? 'Use at least 20 characters.' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!(formKey.currentState?.validate() ?? false)) return;
            Navigator.pop(context, reason.text.trim());
          },
          child: const Text('Submit request'),
        ),
      ],
    );
  }
}
