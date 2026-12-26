import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/voucher/domain/entities/wallet_voucher.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/providers/voucher_provider.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/widgets/save_voucher_button.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/widgets/voucher_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The customer's saved vouchers (`/vouchers`), the ones to use first on top.
class VoucherWalletScreen extends ConsumerWidget {
  const VoucherWalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final moneyLocale = ref.watch(moneyLocaleProvider);
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.voucherWalletTitle)),
      body: ResponsiveCenter(
        child: ref
            .watch(voucherWalletProvider)
            .when(
              loading: () => const AppSkeletonList(),
              error: (error, _) => AppErrorState(
                message: friendlyError(error, l10n),
                onRetry: () => ref.invalidate(voucherWalletProvider),
              ),
              data: (vouchers) => vouchers.isEmpty
                  ? AppEmptyState(
                      icon: Icons.confirmation_number_outlined,
                      title: l10n.voucherWalletEmpty,
                      message: l10n.voucherWalletEmptyBody,
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref.refresh(voucherWalletProvider.future),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(AppSpace.md),
                        itemCount: vouchers.length,
                        separatorBuilder: (_, _) => AppSpace.gapSm,
                        itemBuilder: (context, index) => WalletVoucherCard(
                          key: ValueKey(vouchers[index].voucher.id),
                          item: vouchers[index],
                          moneyLocale: moneyLocale,
                        ),
                      ),
                    ),
            ),
      ),
    );
  }
}

/// One saved voucher; tapping it opens the shop.
@visibleForTesting
class WalletVoucherCard extends StatelessWidget {
  const WalletVoucherCard({super.key, required this.item, required this.moneyLocale});

  final WalletVoucher item;
  final String moneyLocale;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final voucher = item.voucher;
    final soon = item.endsSoon(DateTimeX.nowUtc());
    final language = Localizations.localeOf(context).toLanguageTag();
    final ends = voucher.endsAt?.mediumDateTime24(language) ?? '';
    final note = switch (item.state) {
      .upcoming => l10n.voucherUpcoming,
      .used => l10n.voucherUsed,
      .gone => l10n.voucherGone,
      .expired => l10n.voucherExpired,
      .ready when soon => l10n.voucherEndsSoon(ends),
      .ready => l10n.voucherEnds(ends),
    };
    return Card(
      key: AppWidgetKeys.walletVoucher(voucher.code),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: () => SellerProfileRoute(seller: item.sellerId).push<void>(context),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      voucher.discountText(l10n, moneyLocale),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: .w900,
                        color: item.state == .ready ? null : theme.disabledColor,
                      ),
                    ),
                    Text(item.shopName, style: const TextStyle(fontWeight: .w700)),
                    if (voucher.description.isNotEmpty) Text(voucher.description),
                    if (voucher.minSpendSatang > 0)
                      Text(
                        l10n.voucherMinSpend(
                          (voucher.minSpendSatang / 100).asCurrency(moneyLocale),
                        ),
                      ),
                    if (item.reward) Text(l10n.voucherFollowReward),
                    AppSpace.gapSm,
                    Text(voucher.code, style: const TextStyle(fontWeight: .w900)),
                    Text(
                      note,
                      style: soon
                          ? TextStyle(color: theme.colorScheme.error, fontWeight: .w700)
                          : null,
                    ),
                  ],
                ),
              ),
              if (!item.reward) SaveVoucherButton(voucherId: voucher.id),
            ],
          ),
        ),
      ),
    );
  }
}
