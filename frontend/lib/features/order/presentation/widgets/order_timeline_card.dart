import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_timeline.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// The order's progress from placed to delivered (or cancelled/refunded),
/// with each reached stage's time and the parcel's tracking number.
class OrderTimelineCard extends ConsumerWidget {
  const OrderTimelineCard({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(customerOrderProvider(orderId)).value;
    if (order == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final steps = orderTimeline(order);
    final lastReached = steps.lastIndexWhere((step) => step.reached);
    final timeFormat = DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag()).add_Hm();
    final tracking = order.trackingNumber ?? '';
    final carrier = order.trackingCarrier ?? '';
    return Card(
      key: AppWidgetKeys.orderTimeline,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.orderTimelineTitle,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            AppSpace.gapSm,
            for (final (index, step) in steps.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      step.reached ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: !step.reached
                          ? theme.colorScheme.outlineVariant
                          : index == lastReached
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outline,
                      semanticLabel:
                          step.reached ? l10n.orderTimelineDone : l10n.orderTimelineWaiting,
                    ),
                    AppSpace.gapSm,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _stageLabel(l10n, step.stage),
                            style: TextStyle(
                              fontWeight: index == lastReached ? FontWeight.w800 : FontWeight.w500,
                              color: step.reached ? null : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (step.at != null)
                            Text(
                              timeFormat.format(step.at!.toLocal()),
                              style: theme.textTheme.bodySmall,
                            ),
                          if (step.stage == OrderTimelineStage.shipped &&
                              step.reached &&
                              tracking.isNotEmpty)
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppSpace.sm,
                              children: [
                                Text(
                                  [carrier, tracking].where((part) => part.isNotEmpty).join(' '),
                                ),
                                TextButton.icon(
                                  key: AppWidgetKeys.orderCopyTrackingButton,
                                  onPressed: () => _copy(context, tracking, l10n.trackingCopied),
                                  icon: const Icon(Icons.copy_rounded, size: 18),
                                  label: Text(l10n.copyTrackingNumber),
                                ),
                              ],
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
    final messenger =
        ProviderScope.containerOf(context, listen: false).read(appMessengerProvider).of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.show(message);
  }
}

String _stageLabel(AppLocalizations l10n, OrderTimelineStage stage) => switch (stage) {
      OrderTimelineStage.placed => l10n.orderTimelinePlaced,
      OrderTimelineStage.paid => l10n.orderTimelinePaid,
      OrderTimelineStage.processing => l10n.orderTimelineProcessing,
      OrderTimelineStage.shipped => l10n.orderTimelineShipped,
      OrderTimelineStage.delivered => l10n.orderTimelineDelivered,
      OrderTimelineStage.cancelled => l10n.orderTimelineCancelled,
      OrderTimelineStage.refunded => l10n.orderTimelineRefunded,
    };
