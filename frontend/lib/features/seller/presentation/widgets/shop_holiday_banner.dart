import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:material_ui/material_ui.dart';

/// The day a shop takes orders again, written out in the app's language.
String shopReturnDate(BuildContext context, String until) {
  final day = DateTime.tryParse(until);
  if (day == null) return until;
  return day.longDay(Localizations.localeOf(context).toLanguageTag());
}

/// Says that a shop is on holiday, until when, and its own message.
class ShopHolidayBanner extends StatelessWidget {
  const ShopHolidayBanner({required this.until, this.shopName = '', this.message = '', super.key});

  /// The return date, `YYYY-MM-DD`.
  final String until;

  /// Named when the page shows more than one shop.
  final String shopName;
  final String message;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final date = shopReturnDate(context, until);
    final style = TextStyle(color: colors.onTertiaryContainer);
    return Container(
      width: .infinity,
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: const .all(.circular(14)),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Icon(Icons.beach_access_outlined, color: colors.onTertiaryContainer),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  shopName.isEmpty
                      ? l10n.shopOnHolidayUntil(date)
                      : l10n.namedShopOnHolidayUntil(shopName, date),
                  style: style.copyWith(fontWeight: .w800),
                ),
                if (message.isNotEmpty) Text(message, style: style),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
