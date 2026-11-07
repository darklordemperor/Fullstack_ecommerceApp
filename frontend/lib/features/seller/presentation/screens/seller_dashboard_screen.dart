import 'dart:async';

import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_analytics_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_coupon_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_inventory_ledger_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class SellerDashboardScreen extends ConsumerWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(sellerFulfillmentProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              friendlyError(next.error ?? StateError('Order update failed')),
            ),
          ),
        );
      }
      if (next.successSerial != (previous?.successSerial ?? 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr(ref, 'Order updated', 'อัปเดตคำสั่งซื้อแล้ว')),
          ),
        );
      }
    });
    ref.listen(sellerCouponMutationProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              friendlyError(next.error ?? StateError('Coupon update failed')),
            ),
          ),
        );
      }
      if (next.successSerial != (previous?.successSerial ?? 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(ref, 'Coupon updated', 'อัปเดตคูปองแล้ว'),
            ),
          ),
        );
      }
    });
    final stats = ref.watch(sellerStatsProvider);
    final products = ref.watch(sellerProductsProvider);
    final orders = ref.watch(sellerOrdersProvider);
    final analytics = ref.watch(sellerAnalyticsProvider);
    final coupons = ref.watch(sellerCouponsProvider);
    final productMutation = ref.watch(sellerProductMutationProvider);
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(tr(ref, 'Seller Dashboard', 'แดชบอร์ดผู้ขาย')),
          actions: [
            IconButton(
              tooltip: tr(ref, 'Refresh', 'รีเฟรช'),
              onPressed: productMutation.operation == null ? () => refreshSeller(ref) : null,
              icon: const Icon(Icons.refresh_rounded),
            ),
            IconButton(
              tooltip: 'Edit storefront',
              onPressed: () => context.push('/seller/profile'),
              icon: const Icon(Icons.storefront_outlined),
            ),
          ],
          bottom: AppSegmentedTabBar(
            tabs: [
              Tab(
                child: _TabLabel(
                  icon: Icons.inventory_2_outlined,
                  label: tr(ref, 'Products', 'สินค้า'),
                ),
              ),
              Tab(
                child: _TabLabel(
                  icon: Icons.receipt_long_outlined,
                  label: tr(ref, 'Orders', 'คำสั่งซื้อ'),
                ),
              ),
              const Tab(
                child: _TabLabel(
                  icon: Icons.insights_outlined,
                  label: 'Analytics',
                ),
              ),
              Tab(
                child: _TabLabel(
                  icon: Icons.swap_vert_circle_outlined,
                  label: tr(ref, 'Stock ledger', 'บัญชีสต็อก'),
                ),
              ),
              Tab(
                child: _TabLabel(
                  icon: Icons.confirmation_number_outlined,
                  label: tr(ref, 'Coupons', 'คูปอง'),
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/seller/product'),
          icon: const Icon(Icons.add),
          label: Text(tr(ref, 'Product', 'สินค้า')),
        ),
        body: Column(
          children: [
            stats.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(AppSpace.md),
                child: AppErrorState(
                  message: friendlyError(e),
                  onRetry: () => ref.invalidate(sellerStatsProvider),
                ),
              ),
              data: (s) => Padding(
                padding: const EdgeInsets.all(AppSpace.md),
                child: Row(
                  children: [
                    _StatCard(
                      label: tr(ref, 'Products', 'สินค้า'),
                      value: '${s['total_products'] ?? 0}',
                    ),
                    _StatCard(
                      label: tr(ref, 'Orders', 'คำสั่งซื้อ'),
                      value: '${s['total_orders'] ?? 0}',
                    ),
                    _StatCard(
                      label: tr(ref, 'Revenue', 'รายได้'),
                      value: NumberFormat.currency(
                        locale: moneyLocale(ref),
                        symbol: '\u0E3F',
                      ).format(s['total_revenue'] ?? 0),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  products.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => AppErrorState(
                      message: friendlyError(e),
                      onRetry: () => ref.invalidate(sellerProductsProvider),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return AppEmptyState(
                          icon: Icons.add_business_outlined,
                          title: tr(ref, 'No products yet', 'ยังไม่มีสินค้า'),
                          message: tr(
                            ref,
                            'Create your first product to start selling.',
                            'สร้างสินค้าชิ้นแรกเพื่อเริ่มขาย',
                          ),
                          action: FilledButton.icon(
                            onPressed: () => context.push('/seller/product'),
                            icon: const Icon(Icons.add),
                            label: Text(
                              tr(ref, 'Create product', 'สร้างสินค้า'),
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => AppSpace.gapSm,
                        itemBuilder: (_, i) => Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(10),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: AppProductImage(
                                image: items[i].mainImage,
                                width: 60,
                                height: 60,
                              ),
                            ),
                            title: Text(
                              items[i].name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F').format(items[i].price)} - ${tr(ref, 'Stock', 'คงเหลือ')} ${items[i].stock}',
                            ),
                            trailing: Wrap(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit),
                                  onPressed: () => context.push(
                                    '/seller/product?id=${items[i].id}',
                                  ),
                                ),
                                IconButton(
                                  icon: productMutation.isDeleting(items[i].id)
                                      ? const SizedBox.square(
                                          dimension: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.delete_outline),
                                  onPressed: productMutation.operation == null
                                      ? () => _confirmDelete(
                                            context,
                                            ref,
                                            items[i].id,
                                          )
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
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => AppErrorState(
                      message: friendlyError(e),
                      onRetry: () => ref.invalidate(sellerOrdersProvider),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        return AppEmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: tr(ref, 'No orders yet', 'ยังไม่มีคำสั่งซื้อ'),
                          message: tr(
                            ref,
                            'Orders from customers will appear here.',
                            'คำสั่งซื้อจากลูกค้าจะแสดงที่นี่',
                          ),
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(AppSpace.md),
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final order = items[i];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpace.sm),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  ListTile(
                                    title: Text(
                                      order.customerName.isEmpty
                                          ? tr(ref, 'Customer', 'ลูกค้า')
                                          : order.customerName,
                                    ),
                                    subtitle: Text(
                                      '${order.items.length} ${tr(ref, 'items', 'รายการ')} - ${NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F').format(order.totalBaht)}',
                                    ),
                                    trailing: Chip(
                                      label: Text(
                                        orderStatusLabel(ref, order.status),
                                      ),
                                    ),
                                  ),
                                  _FulfillmentAction(
                                    orderId: order.id,
                                    status: order.status,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  _AnalyticsTab(analytics: analytics),
                  const SellerInventoryLedgerTab(),
                  _CouponsTab(coupons: coupons),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'delete-seller-product'),
      builder: (_) => AlertDialog(
        title: Text(tr(ref, 'Delete product?', 'ลบสินค้า?')),
        content: Text(
          tr(
            ref,
            'This product will be removed from your shop.',
            'สินค้านี้จะถูกลบออกจากร้านของคุณ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(ref, 'Cancel', 'ยกเลิก')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(ref, 'Delete', 'ลบ')),
          ),
        ],
      ),
    );
    if (ok == true) {
      final deleted = await ref.read(sellerProductMutationProvider.notifier).delete(id);
      if (!context.mounted || deleted) return;
      final error = ref.read(sellerProductMutationProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            friendlyError(error ?? StateError('Unable to delete product')),
          ),
        ),
      );
    }
  }
}

class _CouponsTab extends ConsumerWidget {
  const _CouponsTab({required this.coupons});

  final AsyncValue<List<SellerCouponModel>> coupons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mutation = ref.watch(sellerCouponMutationProvider);
    return coupons.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorState(
        message: friendlyError(error),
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(ref, 'Shop vouchers', 'คูปองร้านค้า'),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr(
                              ref,
                              'Create seller-funded offers and control when customers can use them.',
                              'สร้างส่วนลดที่ร้านค้าเป็นผู้สนับสนุนและควบคุมช่วงเวลาใช้งาน',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: mutation.updatingCouponId == null
                          ? () => _createCoupon(context, ref)
                          : null,
                      icon: const Icon(Icons.add),
                      label: Text(tr(ref, 'Create', 'สร้าง')),
                    ),
                  ],
                ),
              ),
            ),
            if (items.isEmpty)
              AppEmptyState(
                icon: Icons.confirmation_number_outlined,
                title: tr(ref, 'No coupons yet', 'ยังไม่มีคูปอง'),
                message: tr(
                  ref,
                  'Create a shop voucher to reward customers.',
                  'สร้างคูปองร้านค้าเพื่อมอบส่วนลดให้ลูกค้า',
                ),
              )
            else
              for (final coupon in items)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            child: Icon(Icons.local_offer_outlined),
                          ),
                          title: Text(
                            coupon.code,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          subtitle: Text(coupon.description),
                          trailing: Chip(
                            label: Text(coupon.status.toUpperCase()),
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Chip(label: Text(_discountLabel(ref, coupon))),
                            Chip(
                              label: Text(
                                '${coupon.usedCount}/${coupon.maxUses == 0 ? '∞' : coupon.maxUses} ${tr(ref, 'used', 'ใช้แล้ว')}',
                              ),
                            ),
                            if (coupon.endsAt != null)
                              Chip(
                                label: Text(
                                  '${tr(ref, 'Ends', 'สิ้นสุด')} ${DateFormat.yMMMd().format(coupon.endsAt!.toLocal())}',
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
                                      .read(
                                        sellerCouponMutationProvider.notifier,
                                      )
                                      .updateStatus(
                                        coupon.id,
                                        coupon.canPause ? 'paused' : 'active',
                                      ),
                              icon: mutation.updatingCouponId == coupon.id
                                  ? const SizedBox.square(
                                      dimension: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Icon(
                                      coupon.canPause
                                          ? Icons.pause_circle_outline
                                          : Icons.play_circle_outline,
                                    ),
                              label: Text(
                                coupon.canPause
                                    ? tr(ref, 'Pause', 'หยุดชั่วคราว')
                                    : tr(ref, 'Activate', 'เปิดใช้งาน'),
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

  String _discountLabel(WidgetRef ref, SellerCouponModel coupon) {
    if (coupon.discountType == 'percent') {
      return '${coupon.discountValue}% ${tr(ref, 'off', 'ส่วนลด')}';
    }
    return NumberFormat.currency(
      locale: moneyLocale(ref),
      symbol: '\u0E3F',
    ).format(coupon.discountValue / 100);
  }

  Future<void> _createCoupon(BuildContext context, WidgetRef ref) async {
    final draft = await _showCouponDialog(context, ref);
    if (draft == null || !context.mounted) return;
    unawaited(
      ref.read(sellerCouponMutationProvider.notifier).create(draft),
    );
  }
}

Future<SellerCouponDraft?> _showCouponDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final code = TextEditingController();
  final description = TextEditingController();
  final discountValue = TextEditingController(text: '10');
  final minSpend = TextEditingController(text: '0');
  final maxUses = TextEditingController(text: '100');
  var discountType = 'percent';
  var visibility = 'public';
  final now = DateTime.now().toUtc();
  final result = await showDialog<SellerCouponDraft>(
    context: context,
    routeSettings: const RouteSettings(name: 'create-seller-coupon'),
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(tr(ref, 'Create shop voucher', 'สร้างคูปองร้านค้า')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: code,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: tr(ref, 'Coupon code', 'รหัสคูปอง'),
                  hintText: 'SHOP10',
                ),
              ),
              AppSpace.gapSm,
              TextField(
                controller: description,
                decoration: InputDecoration(
                  labelText: tr(ref, 'Description', 'รายละเอียด'),
                ),
              ),
              AppSpace.gapSm,
              DropdownButtonFormField<String>(
                initialValue: discountType,
                decoration: InputDecoration(
                  labelText: tr(ref, 'Discount type', 'ประเภทส่วนลด'),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'percent',
                    child: Text(tr(ref, 'Percent', 'เปอร์เซ็นต์')),
                  ),
                  DropdownMenuItem(
                    value: 'fixed',
                    child: Text(tr(ref, 'Fixed amount', 'จำนวนเงินคงที่')),
                  ),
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
                decoration: const InputDecoration(
                  labelText: 'Voucher audience',
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'public',
                    child: Text('Everyone'),
                  ),
                  DropdownMenuItem(
                    value: 'followers',
                    child: Text('First-time follower reward'),
                  ),
                  DropdownMenuItem(
                    value: 'code_only',
                    child: Text('Code only'),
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
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: discountType == 'percent'
                      ? tr(ref, 'Discount percent', 'เปอร์เซ็นต์ส่วนลด')
                      : tr(ref, 'Discount amount (THB)', 'ส่วนลด (บาท)'),
                ),
              ),
              AppSpace.gapSm,
              TextField(
                controller: minSpend,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: tr(ref, 'Minimum spend (THB)', 'ยอดขั้นต่ำ (บาท)'),
                ),
              ),
              AppSpace.gapSm,
              TextField(
                controller: maxUses,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: tr(ref, 'Usage limit', 'จำนวนสิทธิ์'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr(ref, 'Cancel', 'ยกเลิก')),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(discountValue.text.trim()) ?? 0;
              final minimum = int.tryParse(minSpend.text.trim()) ?? -1;
              final limit = int.tryParse(maxUses.text.trim()) ?? 0;
              if (code.text.trim().isEmpty ||
                  description.text.trim().isEmpty ||
                  value <= 0 ||
                  minimum < 0 ||
                  limit <= 0 ||
                  (discountType == 'percent' && value > 100)) {
                return;
              }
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
            child: Text(tr(ref, 'Create', 'สร้าง')),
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

class _AnalyticsTab extends ConsumerWidget {
  const _AnalyticsTab({required this.analytics});

  final AsyncValue<SellerAnalyticsModel> analytics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F');
    return analytics.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorState(
        message: friendlyError(error),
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
                _AnalyticsMetric(
                  label: '30-day revenue',
                  value: money.format(value.revenueSatang / 100),
                  icon: Icons.payments_outlined,
                ),
                _AnalyticsMetric(
                  label: 'Paid orders',
                  value: '${value.paidOrders}',
                  icon: Icons.receipt_long_outlined,
                ),
                _AnalyticsMetric(
                  label: 'Units sold',
                  value: '${value.unitsSold}',
                  icon: Icons.inventory_2_outlined,
                ),
                _AnalyticsMetric(
                  label: 'Average order',
                  value: money.format(value.averageOrderSatang / 100),
                  icon: Icons.analytics_outlined,
                ),
                _AnalyticsMetric(
                  label: 'Low stock',
                  value: '${value.lowStockProducts}',
                  icon: Icons.warning_amber_rounded,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Top products',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            if (value.topProducts.isEmpty)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.insights_outlined),
                  title: Text('No paid sales in this period'),
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (final product in value.topProducts)
                      ListTile(
                        title: Text(
                          product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text('${product.unitsSold} units sold'),
                        trailing: Text(money.format(product.salesSatang / 100)),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            Text(
              'Daily performance',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (final day in value.daily.reversed.take(14))
                    ListTile(
                      dense: true,
                      title: Text(day.date),
                      subtitle: Text('${day.orders} orders'),
                      trailing: Text(money.format(day.revenueSatang / 100)),
                    ),
                  if (value.daily.isEmpty) const ListTile(title: Text('No daily sales yet')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsMetric extends StatelessWidget {
  const _AnalyticsMetric({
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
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

class _FulfillmentAction extends ConsumerWidget {
  const _FulfillmentAction({
    required this.orderId,
    required this.status,
  });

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
      'processing' => tr(ref, 'Start processing', 'เริ่มจัดเตรียม'),
      'shipped' => tr(ref, 'Add tracking & ship', 'เพิ่มเลขพัสดุและจัดส่ง'),
      _ => tr(ref, 'Mark delivered', 'ทำเครื่องหมายว่าส่งแล้ว'),
    };
    return Align(
      alignment: Alignment.centerRight,
      child: FilledButton.tonalIcon(
        onPressed: updating
            ? null
            : () {
                if (nextStatus == 'shipped') {
                  unawaited(_showShippingDialog(context, ref));
                } else {
                  unawaited(
                    ref.read(sellerFulfillmentProvider.notifier).update(orderId, nextStatus),
                  );
                }
              },
        icon: updating
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.arrow_forward_rounded),
        label: Text(label),
      ),
    );
  }

  Future<void> _showShippingDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final carrier = TextEditingController();
    final tracking = TextEditingController();
    final result = await showDialog<(String, String)>(
      context: context,
      routeSettings: const RouteSettings(name: 'seller-shipping-details'),
      builder: (dialogContext) => AlertDialog(
        title: Text(tr(ref, 'Shipping details', 'ข้อมูลการจัดส่ง')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: carrier,
              decoration: InputDecoration(
                labelText: tr(ref, 'Carrier', 'บริษัทขนส่ง'),
              ),
            ),
            AppSpace.gapSm,
            TextField(
              controller: tracking,
              decoration: InputDecoration(
                labelText: tr(ref, 'Tracking number', 'เลขพัสดุ'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr(ref, 'Cancel', 'ยกเลิก')),
          ),
          FilledButton(
            onPressed: () {
              final carrierValue = carrier.text.trim();
              final trackingValue = tracking.text.trim();
              if (carrierValue.isEmpty || trackingValue.isEmpty) return;
              Navigator.pop(dialogContext, (carrierValue, trackingValue));
            },
            child: Text(tr(ref, 'Ship order', 'จัดส่งคำสั่งซื้อ')),
          ),
        ],
      ),
    );
    carrier.dispose();
    tracking.dispose();
    if (!context.mounted || result == null) return;
    unawaited(
      ref.read(sellerFulfillmentProvider.notifier).update(
            orderId,
            'shipped',
            trackingCarrier: result.$1,
            trackingNumber: result.$2,
          ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18),
        AppSpace.gapSm,
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          child: Column(
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              AppSpace.gapXs,
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
