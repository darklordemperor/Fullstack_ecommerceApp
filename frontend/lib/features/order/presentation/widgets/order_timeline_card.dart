import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/text_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_timeline.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/parcel_event.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/cancel_order_dialog.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/delivery_window_line.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The order's progress from placed to delivered (or cancelled/refunded),
/// with each reached stage's time and the parcel's tracking number.
class OrderTimelineCard extends ConsumerWidget {
  const OrderTimelineCard({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(customerOrderProvider(orderId).select((state) => state.value));
    if (order == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final steps = orderTimeline(order);
    final lastReached = steps.lastIndexWhere((step) => step.reached);
    final language = Localizations.localeOf(context).toLanguageTag();
    final tracking = order.trackingNumber ?? '';
    final carrier = order.trackingCarrier ?? '';
    return Card(
      key: AppWidgetKeys.orderTimeline,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Text(
              l10n.orderTimelineTitle,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: .w800),
            ),
            if (order.deliveryWindow case final window?
                when !const {'delivered', 'cancelled', 'refunded'}.contains(order.status)) ...[
              AppSpace.gapSm,
              DeliveryWindowLine(window: window),
            ],
            AppSpace.gapSm,
            for (final (index, step) in steps.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: .start,
                  children: [
                    Icon(
                      step.reached ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: switch (step) {
                        _ when !step.reached => theme.colorScheme.outlineVariant,
                        _ when index == lastReached => theme.colorScheme.primary,
                        _ => theme.colorScheme.outline,
                      },
                      semanticLabel: step.reached
                          ? l10n.orderTimelineDone
                          : l10n.orderTimelineWaiting,
                    ),
                    AppSpace.gapSm,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: .start,
                        children: [
                          Text(
                            _stageLabel(l10n, step.stage),
                            style: TextStyle(
                              fontWeight: index == lastReached ? .w800 : .w500,
                              color: step.reached ? null : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (step.at != null)
                            Text(
                              step.at!.mediumDateTime24(language),
                              style: theme.textTheme.bodySmall,
                            ),
                          if (order.cancelReason case final reason? when step.stage == .cancelled)
                            Text(cancelReasonLabel(l10n, reason)),
                          if (order.splitFrom.isNotEmpty && step.stage == .cancelled)
                            Text(l10n.orderSplitFrom(order.splitShortId)),
                          if (step.stage == .shipped && step.reached && tracking.isNotEmpty)
                            Wrap(
                              crossAxisAlignment: .center,
                              spacing: AppSpace.sm,
                              children: [
                                Text([carrier, tracking].joinFilled(' ')),
                                TextButton.icon(
                                  key: AppWidgetKeys.orderCopyTrackingButton,
                                  onPressed: () => _copy(context, tracking, l10n.trackingCopied),
                                  icon: const Icon(Icons.copy_rounded, size: 18),
                                  label: Text(l10n.copyTrackingNumber),
                                ),
                              ],
                            ),
                          if (step.stage == .shipped)
                            for (final event in order.parcelEvents)
                              Text(
                                '${_parcelLabel(l10n, event.status)} · '
                                '${event.at.mediumDateTime24(language)}',
                                style: theme.textTheme.bodySmall,
                              ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context, String text, String message) async {
    final messenger = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(appMessengerProvider).of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.show(message);
  }
}

String _stageLabel(AppLocalizations l10n, OrderTimelineStage stage) => switch (stage) {
  .placed => l10n.orderTimelinePlaced,
  .paid => l10n.orderTimelinePaid,
  .processing => l10n.orderTimelineProcessing,
  .shipped => l10n.orderTimelineShipped,
  .delivered => l10n.orderTimelineDelivered,
  .cancelled => l10n.orderTimelineCancelled,
  .refunded => l10n.orderTimelineRefunded,
};

String _parcelLabel(AppLocalizations l10n, ParcelStatus status) => switch (status) {
  .pickedUp => l10n.parcelPickedUp,
  .inTransit => l10n.parcelInTransit,
  .outForDelivery => l10n.parcelOutForDelivery,
};
