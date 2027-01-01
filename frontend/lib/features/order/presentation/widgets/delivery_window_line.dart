import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/delivery_window.dart';
import 'package:material_ui/material_ui.dart';

/// When an order should arrive: one day, or the first and the last.
class DeliveryWindowLine extends StatelessWidget {
  const DeliveryWindowLine({required this.window, this.shopName = '', super.key});

  final DeliveryWindow window;

  /// Named when the page shows more than one shop.
  final String shopName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).toLanguageTag();
    final from = window.from.shortDate(language);
    final until = window.until.shortDate(language);
    final days = from == until ? from : l10n.deliveryDayRange(from, until);
    return Row(
      crossAxisAlignment: .start,
      spacing: AppSpace.sm,
      children: [
        const Icon(Icons.event_available_outlined, size: 20),
        Expanded(
          child: Text(
            shopName.isEmpty
                ? l10n.deliveryEstimate(days)
                : l10n.namedDeliveryEstimate(shopName, days),
          ),
        ),
      ],
    );
  }
}
