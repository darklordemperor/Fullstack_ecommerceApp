import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/voucher/domain/entities/wallet_voucher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Tells the customer at checkout which saved voucher takes the most off.
class VoucherSuggestionRow extends ConsumerWidget {
  const VoucherSuggestionRow({super.key, required this.suggestion, required this.onUse});

  final VoucherSuggestion suggestion;

  /// Null while a voucher is being applied.
  final VoidCallback? onUse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final amount = (suggestion.discountSatang / 100).asCurrency(ref.watch(moneyLocaleProvider));
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.sm),
      child: Wrap(
        spacing: AppSpace.sm,
        crossAxisAlignment: .center,
        children: [
          Text(context.l10n.voucherSuggestion(amount, suggestion.voucher.shopName)),
          FilledButton.tonal(
            key: AppWidgetKeys.checkoutUseVoucher,
            onPressed: onUse,
            child: Text(context.l10n.voucherUse),
          ),
        ],
      ),
    );
  }
}
