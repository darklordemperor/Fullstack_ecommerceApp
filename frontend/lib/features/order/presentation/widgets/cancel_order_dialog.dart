import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_cancel_reason.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The customer's answer; null from the dialog keeps the order.
class CancelOrderChoice {
  const CancelOrderChoice(this.reason);

  final OrderCancelReason? reason;
}

/// Asks before cancelling, and why. The reason may be left out.
class CancelOrderDialog extends StatefulWidget {
  const CancelOrderDialog({required this.orderCount, super.key});

  /// How many orders of the checkout are cancelled together.
  final int orderCount;

  @override
  State<CancelOrderDialog> createState() => _CancelOrderDialogState();
}

class _CancelOrderDialogState extends State<CancelOrderDialog> {
  OrderCancelReason? _reason;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      // Long Thai copy at large text sizes must scroll, not overflow.
      scrollable: true,
      title: Text(l10n.cancelOrderConfirmTitle),
      content: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(
            [
              l10n.cancelOrderConfirmBody,
              if (widget.orderCount > 1) l10n.cancelOrderConfirmMultiple(widget.orderCount),
            ].join('\n\n'),
          ),
          AppSpace.gapMd,
          Text(l10n.cancelReasonQuestion, style: Theme.of(context).textTheme.titleSmall),
          RadioGroup<OrderCancelReason>(
            groupValue: _reason,
            onChanged: (reason) => setState(() => _reason = reason),
            child: Column(
              children: [
                for (final reason in OrderCancelReason.choices)
                  RadioListTile<OrderCancelReason>(
                    key: AppWidgetKeys.orderCancelReason(reason.name),
                    contentPadding: .zero,
                    value: reason,
                    title: Text(cancelReasonLabel(l10n, reason)),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancelOrderKeep)),
        FilledButton(
          key: AppWidgetKeys.orderCancelConfirmButton,
          style: context.visuals.dangerButtonStyle,
          onPressed: () => Navigator.pop(context, CancelOrderChoice(_reason)),
          child: Text(l10n.cancelOrderButton),
        ),
      ],
    );
  }
}

String cancelReasonLabel(AppLocalizations l10n, OrderCancelReason reason) => switch (reason) {
  .changedMind => l10n.cancelReasonChangedMind,
  .wrongItem => l10n.cancelReasonWrongItem,
  .wrongAddress => l10n.cancelReasonWrongAddress,
  .foundCheaper => l10n.cancelReasonFoundCheaper,
  .shippingCost => l10n.cancelReasonShippingCost,
  .paymentProblem => l10n.cancelReasonPaymentProblem,
  .other => l10n.cancelReasonOther,
  .expired => l10n.cancelReasonExpired,
  .paymentFailed => l10n.cancelReasonPaymentFailed,
  .outOfStock => l10n.cancelReasonOutOfStock,
  .cannotDeliver => l10n.cancelReasonCannotDeliver,
  .wrongPrice => l10n.cancelReasonWrongPrice,
  .customerAsked => l10n.cancelReasonCustomerAsked,
  .notGiven => l10n.cancelReasonNotGiven,
};
