import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/reservation_countdown_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class CheckoutReservationStatusCard extends ConsumerWidget {
  const CheckoutReservationStatusCard({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(customerCheckoutStatusProvider(orderId));
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: status.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(customerCheckoutStatusProvider(orderId)),
          ),
          data: (value) {
            final expiresAt = value.expiresAt?.toLocal();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined),
                    AppSpace.gapSm,
                    Expanded(
                      child: Text(
                        l10n.stockReservation,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ],
                ),
                AppSpace.gapSm,
                Chip(label: Text(l10n.reservationStatus(value.reservationStatus))),
                if (value.reservationStatus == 'reserved' && expiresAt != null) ...[
                  AppSpace.gapSm,
                  Text(
                    l10n.reservationExpiresAt(
                      expiresAt.reservationExpiry(
                        Localizations.localeOf(context).toLanguageTag(),
                      ),
                    ),
                  ),
                  ReservationCountdownText(expiresAt: expiresAt),
                ],
                if (value.reservations.isNotEmpty) ...[
                  AppSpace.gapSm,
                  const Divider(),
                  for (final line in value.reservations)
                    ReservationLineTile(
                      productName: line.productName,
                      variantId: line.variantId,
                      quantity: line.quantity,
                      status: line.status,
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class ReservationLineTile extends StatelessWidget {
  const ReservationLineTile({
    required this.productName,
    required this.variantId,
    required this.quantity,
    required this.status,
    super.key,
  });

  final String productName;
  final String variantId;
  final int quantity;
  final String status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(productName),
          if (variantId.isNotEmpty) Text(variantId),
          Text(
            l10n.reservationLineStatus(
              quantity,
              l10n.reservationStatus(status),
            ),
          ),
        ],
      ),
    );
  }
}
