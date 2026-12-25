import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/flash_sale/presentation/widgets/seller_flash_sales_tab.dart';
import 'package:ecommerce_frontend/features/payout/presentation/widgets/seller_payouts_tab.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_question_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:ecommerce_frontend/features/returns/presentation/widgets/return_widgets.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_coupon_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/hide_product_button.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/order_file_buttons.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/parcel_carrier_field.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_inventory_ledger_tab.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_order_recipient.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_reviews_tab.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/stock_alert_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SellerDashboardScreen extends ConsumerWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(moneyLocaleProvider);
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
    final stats = ref.watch(sellerStatsProvider);
    final products = ref.watch(sellerProductsProvider);
    final orders = ref.watch(sellerOrdersProvider);
    final coupons = ref.watch(sellerCouponsProvider);
    final productMutation = ref.watch(sellerProductMutationProvider);
    return DefaultTabController(
      length: 9,
      child: Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(context.l10n.sellerDashboard),
          actions: [
            IconButton(
              tooltip: context.l10n.refresh,
              onPressed: productMutation.operation == null ? () => refreshSeller(ref) : null,
              icon: const Icon(Icons.refresh_rounded),
            ),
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
            IconButton(
              tooltip: context.l10n.editStorefront,
              onPressed: () => const SellerProfileEditorRoute().push<void>(context),
              icon: const Icon(Icons.storefront_outlined),
            ),
          ],
          bottom: AppSegmentedTabBar(
            tabs: [
              Tab(
                child: SellerTabLabel(
                  icon: Icons.inventory_2_outlined,
                  label: context.l10n.products,
                ),
              ),
              Tab(
                child: SellerTabLabel(
                  icon: Icons.receipt_long_outlined,
                  label: context.l10n.orders,
                ),
              ),
              Tab(
                child: SellerTabLabel(icon: Icons.insights_outlined, label: context.l10n.analytics),
              ),
              Tab(
                child: SellerTabLabel(
                  icon: Icons.swap_vert_circle_outlined,
                  label: context.l10n.stockLedger,
                ),
              ),
              Tab(
                child: SellerTabLabel(
                  icon: Icons.confirmation_number_outlined,
                  label: context.l10n.coupons,
                ),
              ),
              Tab(
                child: SellerTabLabel(
                  icon: Icons.question_answer_outlined,
                  label: context.l10n.sellerQuestionsTab,
                ),
              ),
              Tab(
                child: SellerTabLabel(
                  icon: Icons.reviews_outlined,
                  label: context.l10n.sellerReviewsTab,
                ),
              ),
              Tab(
                child: SellerTabLabel(
                  icon: Icons.bolt_outlined,
                  label: context.l10n.sellerFlashSalesTab,
                ),
              ),
              Tab(
                child: SellerTabLabel(
                  icon: Icons.account_balance_wallet_outlined,
                  label: context.l10n.sellerPayoutsTab,
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: const SellerAddProductButton(),
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: stats.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: AppErrorState(
                    message: friendlyError(e, context.l10n),
                    onRetry: () => ref.invalidate(sellerStatsProvider),
                  ),
                ),
                data: (s) => Padding(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: Row(
                    children: [
                      SellerStatCard(
                        label: context.l10n.products,
                        value: '${s['total_products'] ?? 0}',
                      ),
                      SellerStatCard(
                        label: context.l10n.orders,
                        value: '${s['total_orders'] ?? 0}',
                        accent: true,
                      ),
                      SellerStatCard(
                        label: context.l10n.revenue,
                        value: ((s['total_revenue'] ?? 0) as num).asCurrency(locale),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              products.when(
                loading: () => const AppSkeletonList(),
                error: (e, _) => AppErrorState(
                  message: friendlyError(e, context.l10n),
                  onRetry: () => ref.invalidate(sellerProductsProvider),
                ),
                data: (page) {
                  final items = page.items;
                  final footer = AppLoadMoreFooter(
                    hasMore: page.hasMore,
                    loading: page.loadingMore,
                    failed: page.loadMoreFailed,
                    onLoadMore: () => ref.read(sellerProductsProvider.notifier).loadMore(),
                  );
                  if (items.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.add_business_outlined,
                      title: context.l10n.noProductsYet,
                      message: context.l10n.createYourFirstProductToStart,
                      action: FilledButton.icon(
                        onPressed: () => const SellerProductFormRoute().push<void>(context),
                        icon: const Icon(Icons.add),
                        label: Text(context.l10n.createProduct),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                    itemCount: items.length + 1,
                    separatorBuilder: (_, _) => AppSpace.gapSm,
                    itemBuilder: (_, i) => i == items.length
                        ? footer
                        : Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(10),
                              leading: ClipRRect(
                                borderRadius: const BorderRadius.all(.circular(8)),
                                child: AppProductImage(
                                  image: items[i].mainImage,
                                  width: 60,
                                  height: 60,
                                ),
                              ),
                              title: Text(items[i].name, maxLines: 1, overflow: .ellipsis),
                              subtitle: Column(
                                crossAxisAlignment: .start,
                                mainAxisSize: .min,
                                children: [
                                  Text(
                                    context.l10n.joinedFacts(
                                      items[i].price.asCurrency(locale),
                                      context.l10n.stockCount(items[i].stock),
                                    ),
                                  ),
                                  if (items[i].hidden) const ProductHiddenLabel(),
                                  SellerRestockWaitingLabel(productId: items[i].id),
                                  StockAlertButton(
                                    productId: items[i].id,
                                    productName: items[i].name,
                                  ),
                                  HideProductButton(
                                    productId: items[i].id,
                                    productName: items[i].name,
                                    hidden: items[i].hidden,
                                  ),
                                ],
                              ),
                              trailing: Wrap(
                                children: [
                                  IconButton(
                                    tooltip: context.l10n.editProduct,
                                    icon: const Icon(Icons.edit),
                                    onPressed: () =>
                                        SellerProductFormRoute(id: items[i].id).push<void>(context),
                                  ),
                                  IconButton(
                                    tooltip: context.l10n.delete,
                                    color: Theme.of(context).colorScheme.error,
                                    icon: productMutation.isDeleting(items[i].id)
                                        ? const SizedBox.square(
                                            dimension: 20,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Icon(Icons.delete_outline),
                                    onPressed: productMutation.operation == null
                                        ? () => _confirmDelete(context, ref, items[i].id)
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          ),
                  );
                },
              ),
              orders.when(
                loading: () => const AppSkeletonList(),
                error: (e, _) => AppErrorState(
                  message: friendlyError(e, context.l10n),
                  onRetry: () => ref.invalidate(sellerOrdersProvider),
                ),
                data: (page) {
                  final items = page.items;
                  final footer = AppLoadMoreFooter(
                    hasMore: page.hasMore,
                    loading: page.loadingMore,
                    failed: page.loadMoreFailed,
                    onLoadMore: () => ref.read(sellerOrdersProvider.notifier).loadMore(),
                  );
                  if (items.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: context.l10n.noOrdersYet,
                      message: context.l10n.ordersFromCustomersWillAppearHere,
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(AppSpace.md),
                    itemCount: items.length + 2,
                    itemBuilder: (_, row) {
                      if (row == 0) return const DownloadOrdersButton();
                      if (row > items.length) return footer;
                      final order = items[row - 1];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpace.sm),
                          child: Column(
                            crossAxisAlignment: .stretch,
                            children: [
                              Column(
                                crossAxisAlignment: .start,
                                children: [
                                  Wrap(
                                    spacing: AppSpace.sm,
                                    runSpacing: AppSpace.xs,
                                    crossAxisAlignment: .center,
                                    children: [
                                      Text(
                                        '#${order.shortId}',
                                        style: Theme.of(context).textTheme.titleSmall
                                            ?.copyWith(fontWeight: .w900),
                                      ),
                                      AppOrderStatusBadge(status: order.status),
                                    ],
                                  ),
                                  AppSpace.gapXs,
                                  Text(
                                    order.customerName.isEmpty
                                        ? context.l10n.customer
                                        : order.customerName,
                                  ),
                                  Text(
                                    context.l10n.joinedFacts(
                                      context.l10n.itemCount(order.items.length),
                                      order.totalBaht.asCurrency(locale),
                                    ),
                                  ),
                                ],
                              ),
                              SellerOrderRecipient(
                                recipient: order.shippingRecipient,
                                phone: order.shippingPhone,
                                address: order.deliveryAddress,
                              ),
                              const SizedBox(height: AppSpace.sm),
                              Wrap(
                                alignment: .end,
                                crossAxisAlignment: .center,
                                spacing: AppSpace.sm,
                                children: [
                                  PackingSlipButton(orderId: order.id, status: order.status),
                                  SellerFulfillmentAction(orderId: order.id, status: order.status),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SellerAnalyticsTab(),
              const SellerInventoryLedgerTab(),
              SellerCouponsTab(coupons: coupons),
              const SellerQuestionsTab(),
              const SellerReviewsTab(),
              const SellerFlashSalesTab(),
              const SellerPayoutsTab(),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, String id) async {
    final ok = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'delete-seller-product'),
      builder: (_) => AlertDialog(
        title: Text(context.l10n.deleteProduct),
        content: Text(context.l10n.thisProductWillBeRemovedFrom),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (ok == true) {
      final deleted = await ref.read(sellerProductMutationProvider.notifier).delete(id);
      if (!context.mounted || deleted) return;
      final error = ref.read(sellerProductMutationProvider).error;
      ref
          .read(appMessengerProvider)
          .show(
            context,
            friendlyError(error ?? StateError('Unable to delete product'), context.l10n),
          );
    }
  }
}

@visibleForTesting
class SellerCouponsTab extends ConsumerWidget {
  const SellerCouponsTab({super.key, required this.coupons});

  final AsyncValue<List<SellerCouponModel>> coupons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(moneyLocaleProvider);
    final mutation = ref.watch(sellerCouponMutationProvider);
    return coupons.when(
      loading: () => const AppSkeletonList(rows: 3),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, context.l10n),
        onRetry: () => ref.invalidate(sellerCouponsProvider),
      ),
      data: (items) => RefreshIndicator(
        onRefresh: () => ref.refresh(sellerCouponsProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
          children: [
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
                      onPressed: mutation.updatingCouponId == null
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
              )
            else
              for (final coupon in items)
                Card(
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
                                label: Text(
                                  context.l10n.couponEnds(coupon.endsAt!.mediumDate(locale)),
                                ),
                              ),
                          ],
                        ),
                        if (coupon.canPause || coupon.canActivate)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: mutation.updatingCouponId == coupon.id
                                  ? null
                                  : () => ref
                                        .read(sellerCouponMutationProvider.notifier)
                                        .updateStatus(
                                          coupon.id,
                                          coupon.canPause ? 'paused' : 'active',
                                        ),
                              icon: mutation.updatingCouponId == coupon.id
                                  ? const SizedBox.square(
                                      dimension: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : Icon(
                                      coupon.canPause
                                          ? Icons.pause_circle_outline
                                          : Icons.play_circle_outline,
                                    ),
                              label: Text(
                                coupon.canPause ? context.l10n.pause : context.l10n.activate,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
          ],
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

@visibleForTesting
class SellerAnalyticsTab extends ConsumerWidget {
  const SellerAnalyticsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(moneyLocaleProvider);
    final l10n = context.l10n;
    final analytics = ref.watch(sellerAnalyticsProvider);
    return analytics.when(
      loading: () => const AppSkeletonList(rows: 4),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, l10n),
        onRetry: () => ref.invalidate(sellerAnalyticsProvider),
      ),
      data: (value) => RefreshIndicator(
        onRefresh: () => ref.refresh(sellerAnalyticsProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SellerAnalyticsMetric(
                  label: l10n.revenue30Days,
                  value: (value.revenueSatang / 100).asCurrency(locale),
                  icon: Icons.payments_outlined,
                ),
                SellerAnalyticsMetric(
                  label: l10n.paidOrders,
                  value: '${value.paidOrders}',
                  icon: Icons.receipt_long_outlined,
                ),
                SellerAnalyticsMetric(
                  label: l10n.unitsSold,
                  value: '${value.unitsSold}',
                  icon: Icons.inventory_2_outlined,
                ),
                SellerAnalyticsMetric(
                  label: l10n.averageOrder,
                  value: (value.averageOrderSatang / 100).asCurrency(locale),
                  icon: Icons.analytics_outlined,
                ),
                SellerAnalyticsMetric(
                  label: l10n.lowStock,
                  value: '${value.lowStockProducts}',
                  icon: Icons.warning_amber_rounded,
                ),
                SellerAnalyticsMetric(
                  label: l10n.unitsReturned,
                  value: '${value.unitsReturned}',
                  icon: Icons.assignment_return_outlined,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              l10n.topProducts,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
            ),
            const SizedBox(height: 8),
            if (value.topProducts.isEmpty)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.insights_outlined),
                  title: Text(context.l10n.noPaidSalesInPeriod),
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (final product in value.topProducts)
                      ListTile(
                        title: Text(product.name, maxLines: 1, overflow: .ellipsis),
                        subtitle: Text(l10n.unitsSoldCount(product.unitsSold)),
                        trailing: Text((product.salesSatang / 100).asCurrency(locale)),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            Text(
              l10n.returnsByProduct,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final product in value.returnProducts)
                    ListTile(
                      key: AppWidgetKeys.sellerReturnProduct(product.productId),
                      title: Text(product.name, maxLines: 2, overflow: .ellipsis),
                      subtitle: Text(
                        [
                          if (product.unitsSold > 0)
                            l10n.returnedOfSold(
                              product.unitsReturned,
                              product.unitsSold,
                              (product.returnRateBps / 10000).asPercent(locale),
                            )
                          else
                            l10n.returnedUnits(product.unitsReturned),
                          for (final reason in product.reasons)
                            l10n.returnReasonUnits(
                              returnReasonLabel(l10n, .fromApi(reason.reason)),
                              reason.units,
                            ),
                        ].join('\n'),
                      ),
                    ),
                  if (value.returnProducts.isEmpty) ListTile(title: Text(l10n.noReturnsInPeriod)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.dailyPerformance,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final day in value.daily.reversed.take(14))
                    ListTile(
                      dense: true,
                      title: Text(day.date),
                      subtitle: Text(l10n.orderCount(day.orders)),
                      trailing: Text((day.revenueSatang / 100).asCurrency(locale)),
                    ),
                  if (value.daily.isEmpty) ListTile(title: Text(context.l10n.noDailySalesYet)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

@visibleForTesting
class SellerAnalyticsMetric extends StatelessWidget {
  const SellerAnalyticsMetric({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                value,
                maxLines: 1,
                overflow: .ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
              ),
              const SizedBox(height: 4),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}

@visibleForTesting
class SellerFulfillmentAction extends ConsumerWidget {
  const SellerFulfillmentAction({super.key, required this.orderId, required this.status});

  final String orderId;
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updating = ref.watch(sellerFulfillmentProvider).updatingOrderId == orderId;
    final nextStatus = switch (status) {
      'paid' => 'processing',
      'processing' => 'shipped',
      'shipped' => 'delivered',
      _ => null,
    };
    if (nextStatus == null) return const SizedBox.shrink();
    final label = switch (nextStatus) {
      'processing' => context.l10n.startProcessing,
      'shipped' => context.l10n.addTrackingShip,
      _ => context.l10n.markDelivered,
    };
    return FilledButton.tonalIcon(
      onPressed: updating
          ? null
          : () {
              if (nextStatus == 'shipped') {
                unawaited(_showShippingDialog(context, ref));
              } else {
                unawaited(ref.read(sellerFulfillmentProvider.notifier).update(orderId, nextStatus));
              }
            },
      icon: updating
          ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.arrow_forward_rounded),
      label: Text(label),
    );
  }

  Future<void> _showShippingDialog(BuildContext context, WidgetRef ref) async {
    final carrier = TextEditingController();
    final tracking = TextEditingController();
    final result = await showDialog<(String, String)>(
      context: context,
      routeSettings: const RouteSettings(name: 'seller-shipping-details'),
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(dialogContext.l10n.shippingDetails),
        content: Column(
          mainAxisSize: .min,
          children: [
            ParcelCarrierField(controller: carrier),
            AppSpace.gapSm,
            TextField(
              controller: tracking,
              decoration: InputDecoration(labelText: dialogContext.l10n.trackingNumber),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(dialogContext.l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final carrierValue = carrier.text.trim();
              final trackingValue = tracking.text.trim();
              if (carrierValue.isEmpty || trackingValue.isEmpty) return;
              Navigator.pop(dialogContext, (carrierValue, trackingValue));
            },
            child: Text(dialogContext.l10n.shipOrder),
          ),
        ],
      ),
    );
    carrier.dispose();
    tracking.dispose();
    if (!context.mounted || result == null) return;
    unawaited(
      ref
          .read(sellerFulfillmentProvider.notifier)
          .update(orderId, 'shipped', trackingCarrier: result.$1, trackingNumber: result.$2),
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

@visibleForTesting
class SellerStatCard extends StatelessWidget {
  const SellerStatCard({super.key, required this.label, required this.value, this.accent = false});

  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xs),
        child: AppStatTile(label: label, value: value, accent: accent, centered: true),
      ),
    );
  }
}

/// The add-product button, shown only on the Products tab: on the other
/// tabs it covered their last rows and did not belong to their content.
class SellerAddProductButton extends StatelessWidget {
  const SellerAddProductButton({super.key});

  @override
  Widget build(BuildContext context) {
    final tabs = DefaultTabController.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ListenableBuilder(
      listenable: tabs,
      builder: (context, _) => AnimatedScale(
        scale: tabs.index == 0 ? 1 : 0,
        duration: reduceMotion ? .zero : const Duration(milliseconds: 120),
        child: FloatingActionButton.extended(
          heroTag: 'seller-add-product',
          tooltip: context.l10n.product,
          onPressed: tabs.index == 0
              ? () => const SellerProductFormRoute().push<void>(context)
              : null,
          icon: const Icon(Icons.add),
          label: Text(context.l10n.product),
        ),
      ),
    );
  }
}

/// "N customers waiting" under a seller's product that customers asked to
/// hear about when it is back in stock. Shows nothing without demand.
@visibleForTesting
class SellerRestockWaitingLabel extends ConsumerWidget {
  const SellerRestockWaitingLabel({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final waiting = ref.watch(
      sellerRestockWaitingProvider.select((demand) => demand.value?[productId]),
    );
    if (waiting case final count? when count > 0) {
      final colors = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(Icons.notifications_active_outlined, size: 16, color: colors.primary),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                l10n.restockWaitingCount(count),
                style: TextStyle(color: colors.primary, fontWeight: .w700),
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// Shoppers' questions on the seller's products, unanswered first, each with
/// a button to answer (or edit the answer).
@visibleForTesting
class SellerQuestionsTab extends ConsumerWidget {
  const SellerQuestionsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    ref.listen(productQuestionMutationProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        final error = next.error ?? StateError('Answer failed');
        ref.read(appMessengerProvider).show(context, friendlyError(error, l10n));
      }
      if (next.answeredSerial != (previous?.answeredSerial ?? 0)) {
        ref.read(appMessengerProvider).show(context, l10n.answerSaved);
      }
    });
    final questions = ref.watch(sellerQuestionsProvider);
    final busy = ref.watch(productQuestionMutationProvider.select((state) => state.running));
    return questions.when(
      loading: () => const AppSkeletonList(),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, l10n),
        onRetry: () => ref.invalidate(sellerQuestionsProvider),
      ),
      data: (page) {
        if (page.items.isEmpty) {
          return AppEmptyState(
            icon: Icons.question_answer_outlined,
            title: l10n.sellerQuestionsTab,
            message: l10n.noSellerQuestions,
          );
        }
        return ListView(
          padding: const EdgeInsets.all(AppSpace.md),
          children: [
            for (final question in page.items)
              Card(
                child: Padding(
                  padding: const EdgeInsets.only(left: 14, top: 10, right: 8),
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      if (question.productName case final name?)
                        Text(
                          name,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: Theme.of(context).colorScheme.primary),
                        ),
                      ProductQuestionTile(
                        question: question.question,
                        askedBy: question.customerName,
                        answer: question.answer,
                        trailing: TextButton(
                          key: AppWidgetKeys.sellerAnswerQuestionButton,
                          onPressed: busy
                              ? null
                              : () => _answer(
                                  context,
                                  ref,
                                  questionId: question.id,
                                  currentAnswer: question.answer,
                                ),
                          child: Text(question.isAnswered ? l10n.editAnswer : l10n.answerQuestion),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            AppLoadMoreFooter(
              hasMore: page.hasMore,
              loading: page.loadingMore,
              failed: page.loadMoreFailed,
              onLoadMore: () => ref.read(sellerQuestionsProvider.notifier).loadMore(),
            ),
          ],
        );
      },
    );
  }

  /// Opens the answer dialog and sends the answer it returns.
  Future<void> _answer(
    BuildContext context,
    WidgetRef ref, {
    required String questionId,
    required String? currentAnswer,
  }) async {
    final l10n = context.l10n;
    final answer = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'answer-product-question'),
      builder: (_) => ProductTextEntryDialog(
        title: currentAnswer == null ? l10n.answerQuestion : l10n.editAnswer,
        label: l10n.answerFieldLabel,
        minLength: 2,
        maxLength: 1000,
        initialText: currentAnswer ?? '',
      ),
    );
    if (answer == null) return;
    await ref.read(productQuestionMutationProvider.notifier).answer(questionId, answer);
  }
}
