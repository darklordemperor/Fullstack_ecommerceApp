import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_coupon_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

@visibleForTesting
class SellerCouponsTab extends ConsumerWidget {
  const SellerCouponsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(moneyLocaleProvider);
    final coupons = ref.watch(sellerCouponsProvider);
    final updatingCouponId = ref.watch(
      sellerCouponMutationProvider.select((state) => state.updatingCouponId),
    );
    return coupons.when(
      loading: () => const AppSkeletonList(rows: 3),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, context.l10n),
        onRetry: () => ref.invalidate(sellerCouponsProvider),
      ),
      data: (items) => RefreshIndicator(
        onRefresh: () => ref.refresh(sellerCouponsProvider.future),
        child: AppSectionedList(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
          leading: [
            Card(
              child: ListTile(
                key: AppWidgetKeys.shopNewsOpen,
                leading: const Icon(Icons.campaign_outlined),
                title: Text(context.l10n.shopNewsTitle),
                subtitle: Text(context.l10n.shopNewsHint),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => const ShopNewsRoute().push<void>(context),
              ),
            ),
            Card(
              child: ListTile(
                key: AppWidgetKeys.bundlesOpen,
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(context.l10n.bundlesTitle),
                subtitle: Text(context.l10n.bundlesHint),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => const SellerBundlesRoute().push<void>(context),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: .start,
                        children: [
                          Text(
                            context.l10n.shopVouchers,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: .w900),
                          ),
                          const SizedBox(height: 4),
                          Text(context.l10n.createSellerFundedOffersAndControl),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: updatingCouponId == null
                          ? () => _createCoupon(context, ref)
                          : null,
                      icon: const Icon(Icons.add),
                      label: Text(context.l10n.create),
                    ),
                  ],
                ),
              ),
            ),
            if (items.isEmpty)
              AppEmptyState(
                icon: Icons.confirmation_number_outlined,
                title: context.l10n.noCouponsYet,
                message: context.l10n.createAShopVoucherToReward,
              ),
          ],
          itemCount: items.length,
          itemBuilder: (context, index) {
            final coupon = items[index];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(child: Icon(Icons.local_offer_outlined)),
                      title: Text(coupon.code, style: const TextStyle(fontWeight: .w900)),
                      subtitle: Text(coupon.description),
                      trailing: Chip(label: Text(coupon.status.toUpperCase())),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(label: Text(_discountLabel(context, locale, coupon))),
                        Chip(
                          label: Text(
                            context.l10n.couponUses(
                              coupon.usedCount,
                              coupon.maxUses == 0 ? '∞' : '${coupon.maxUses}',
                            ),
                          ),
                        ),
                        if (coupon.endsAt != null)
                          Chip(
                            label: Text(context.l10n.couponEnds(coupon.endsAt!.mediumDate(locale))),
                          ),
                      ],
                    ),
                    if (coupon.canPause || coupon.canActivate)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: updatingCouponId == coupon.id
                              ? null
                              : () => ref
                                    .read(sellerCouponMutationProvider.notifier)
                                    .updateStatus(coupon.id, coupon.canPause ? 'paused' : 'active'),
                          icon: updatingCouponId == coupon.id
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(
                                  coupon.canPause
                                      ? Icons.pause_circle_outline
                                      : Icons.play_circle_outline,
                                ),
                          label: Text(coupon.canPause ? context.l10n.pause : context.l10n.activate),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _discountLabel(BuildContext context, String locale, SellerCouponModel coupon) {
    if (coupon.discountType == 'percent') {
      return context.l10n.percentOff(coupon.discountValue);
    }
    return (coupon.discountValue / 100).asCurrency(locale);
  }

  Future<void> _createCoupon(BuildContext context, WidgetRef ref) async {
    final draft = await _showCouponDialog(context, ref);
    if (draft == null || !context.mounted) return;
    unawaited(ref.read(sellerCouponMutationProvider.notifier).create(draft));
  }
}

Future<SellerCouponDraft?> _showCouponDialog(BuildContext context, WidgetRef ref) async {
  final code = TextEditingController();
  final description = TextEditingController();
  final discountValue = TextEditingController(text: '10');
  final minSpend = TextEditingController(text: '0');
  final maxUses = TextEditingController(text: '100');
  String discountType = 'percent';
  String visibility = 'public';
  final now = DateTimeX.nowUtc();
  final result = await showDialog<SellerCouponDraft>(
    context: context,
    routeSettings: const RouteSettings(name: 'create-seller-coupon'),
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(context.l10n.createShopVoucher),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            children: [
              TextField(
                controller: code,
                textCapitalization: .characters,
                decoration: InputDecoration(
                  labelText: context.l10n.couponCode,
                  hintText: context.l10n.shopCouponCodeHint,
                ),
              ),
              AppSpace.gapSm,
              TextField(
                controller: description,
                decoration: InputDecoration(labelText: context.l10n.description),
              ),
              AppSpace.gapSm,
              DropdownButtonFormField<String>(
                initialValue: discountType,
                decoration: InputDecoration(labelText: context.l10n.discountType),
                items: [
                  DropdownMenuItem(value: 'percent', child: Text(context.l10n.percent)),
                  DropdownMenuItem(value: 'fixed', child: Text(context.l10n.fixedAmount)),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => discountType = value);
                  }
                },
              ),
              AppSpace.gapSm,
              DropdownButtonFormField<String>(
                initialValue: visibility,
                decoration: InputDecoration(labelText: context.l10n.sellerVoucherAudience),
                items: [
                  DropdownMenuItem(
                    value: 'public',
                    child: Text(context.l10n.couponVisibilityEveryone),
                  ),
                  DropdownMenuItem(
                    value: 'followers',
                    child: Text(context.l10n.sellerFirstFollowerReward),
                  ),
                  DropdownMenuItem(
                    value: 'code_only',
                    child: Text(context.l10n.couponVisibilityCodeOnly),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => visibility = value);
                  }
                },
              ),
              AppSpace.gapSm,
              TextField(
                controller: discountValue,
                keyboardType: .number,
                decoration: InputDecoration(
                  labelText: discountType == 'percent'
                      ? context.l10n.discountPercent
                      : context.l10n.discountAmountThb,
                ),
              ),
              AppSpace.gapSm,
              TextField(
                controller: minSpend,
                keyboardType: .number,
                decoration: InputDecoration(labelText: context.l10n.minimumSpendThb),
              ),
              AppSpace.gapSm,
              TextField(
                controller: maxUses,
                keyboardType: .number,
                decoration: InputDecoration(labelText: context.l10n.usageLimit),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(discountValue.text.trim()) ?? 0;
              final minimum = int.tryParse(minSpend.text.trim()) ?? -1;
              final limit = int.tryParse(maxUses.text.trim()) ?? 0;
              final named = code.text.trim().isNotEmpty && description.text.trim().isNotEmpty;
              final validValue = value > 0 && (discountType != 'percent' || value <= 100);
              if (!named || !validValue || minimum < 0 || limit <= 0) return;
              Navigator.pop(
                dialogContext,
                SellerCouponDraft(
                  code: code.text,
                  description: description.text,
                  discountType: discountType,
                  discountValue: discountType == 'fixed' ? value * 100 : value,
                  minSpendSatang: minimum * 100,
                  maxUses: limit,
                  startsAt: now,
                  endsAt: now.add(const Duration(days: 30)),
                  visibility: visibility,
                ),
              );
            },
            child: Text(context.l10n.create),
          ),
        ],
      ),
    ),
  );
  code.dispose();
  description.dispose();
  discountValue.dispose();
  minSpend.dispose();
  maxUses.dispose();
  return result;
}
