import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/flash_sale/presentation/widgets/seller_flash_sales_tab.dart';
import 'package:ecommerce_frontend/features/payout/presentation/widgets/seller_payouts_tab.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_staff.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_staff_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_analytics_tab.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_coupons_tab.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_inventory_ledger_tab.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_orders_tab.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_products_tab.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_questions_tab.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_reviews_tab.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_stats_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SellerDashboardScreen extends ConsumerWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(sellerFulfillmentProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        ref
            .read(appMessengerProvider)
            .show(
              context,
              friendlyError(next.error ?? StateError('Order update failed'), context.l10n),
            );
      }
      if (next.successSerial != (previous?.successSerial ?? 0)) {
        ref.read(appMessengerProvider).show(context, context.l10n.orderUpdated);
      }
    });
    ref.listen(sellerCouponMutationProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        ref
            .read(appMessengerProvider)
            .show(
              context,
              friendlyError(next.error ?? StateError('Coupon update failed'), context.l10n),
            );
      }
      if (next.successSerial != (previous?.successSerial ?? 0)) {
        ref.read(appMessengerProvider).show(context, context.l10n.couponUpdated);
      }
    });
    // Null for the owner, who can do everything.
    final staff = ref.watch(myShopWorkProvider.select((work) => work.value?.membership));
    final owner = staff == null;
    bool may(StaffPermission permission) => owner || staff.permissions.contains(permission);
    final l10n = context.l10n;
    final tabs = <(IconData, String, Widget)>[
      if (may(.products)) (Icons.inventory_2_outlined, l10n.products, const SellerProductsTab()),
      if (may(.orders)) (Icons.receipt_long_outlined, l10n.orders, const SellerOrdersTab()),
      if (owner) (Icons.insights_outlined, l10n.analytics, const SellerAnalyticsTab()),
      if (may(.products))
        (Icons.swap_vert_circle_outlined, l10n.stockLedger, const SellerInventoryLedgerTab()),
      if (owner) (Icons.confirmation_number_outlined, l10n.coupons, const SellerCouponsTab()),
      if (may(.customers))
        (Icons.question_answer_outlined, l10n.sellerQuestionsTab, const SellerQuestionsTab()),
      if (may(.customers))
        (Icons.reviews_outlined, l10n.sellerReviewsTab, const SellerReviewsTab()),
      if (owner) (Icons.bolt_outlined, l10n.sellerFlashSalesTab, const SellerFlashSalesTab()),
      if (owner)
        (Icons.account_balance_wallet_outlined, l10n.sellerPayoutsTab, const SellerPayoutsTab()),
    ];
    final idle = ref.watch(
      sellerProductMutationProvider.select((mutation) => mutation.operation == null),
    );
    return DefaultTabController(
      // The controller cannot change its length.
      key: ValueKey(tabs.length),
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(staff?.shopName ?? l10n.sellerDashboard),
          actions: [
            IconButton(
              tooltip: context.l10n.refresh,
              onPressed: idle ? () => refreshSeller(ref) : null,
              icon: const Icon(Icons.refresh_rounded),
            ),
            if (may(.products))
              PopupMenuButton<bool>(
                tooltip: context.l10n.productFilesMenu,
                icon: const Icon(Icons.upload_file_outlined),
                onSelected: (update) => update
                    ? const ProductUpdateRoute().push<void>(context)
                    : const ProductImportRoute().push<void>(context),
                itemBuilder: (context) => [
                  PopupMenuItem(value: false, child: Text(context.l10n.productImportTitle)),
                  PopupMenuItem(value: true, child: Text(context.l10n.productUpdateTitle)),
                ],
              ),
            if (owner)
              IconButton(
                tooltip: l10n.staffTitle,
                onPressed: () => const ShopStaffRoute().push<void>(context),
                icon: const Icon(Icons.group_outlined),
              ),
            if (owner)
              IconButton(
                tooltip: context.l10n.editStorefront,
                onPressed: () => const SellerProfileEditorRoute().push<void>(context),
                icon: const Icon(Icons.storefront_outlined),
              ),
          ],
          bottom: AppSegmentedTabBar(
            tabs: [
              for (final (icon, label, _) in tabs)
                Tab(
                  child: SellerTabLabel(icon: icon, label: label),
                ),
            ],
          ),
        ),
        floatingActionButton: may(.products) ? const SellerAddProductButton() : null,
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            if (owner) const SliverToBoxAdapter(child: SellerStatsHeader()),
          ],
          body: TabBarView(children: [for (final (_, _, page) in tabs) page]),
        ),
      ),
    );
  }
}

@visibleForTesting
class SellerTabLabel extends StatelessWidget {
  const SellerTabLabel({super.key, required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      mainAxisAlignment: .center,
      children: [
        Icon(icon, size: 18),
        AppSpace.gapSm,
        Flexible(child: Text(label, overflow: .ellipsis)),
      ],
    );
  }
}
