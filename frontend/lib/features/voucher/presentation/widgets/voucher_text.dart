import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';

extension VoucherText on ShopVoucherModel {
  /// "10% off" or "฿50.00 off".
  String discountText(AppLocalizations l10n, String moneyLocale) => discountType == 'percent'
      ? l10n.percentOff(discountValue)
      : l10n.amountOff((discountValue / 100).asCurrency(moneyLocale));
}
