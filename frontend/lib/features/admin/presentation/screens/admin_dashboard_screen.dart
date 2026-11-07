import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  final searchController = TextEditingController();
  String query = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(adminMutationProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              friendlyError(next.error ?? StateError('Admin action failed')),
            ),
          ),
        );
      }
    });
    final stats = ref.watch(adminStatsProvider);
    final users = ref.watch(adminUsersProvider);
    final products = ref.watch(adminProductsProvider);
    final orders = ref.watch(adminOrdersProvider);
    final mutation = ref.watch(adminMutationProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(l10n.adminDashboard),
          actions: [
            IconButton(
              tooltip: l10n.refresh,
              onPressed: mutation.isRunning ? null : () => refreshAdmin(ref),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: AppSegmentedTabBar(
            tabs: [
              Tab(
                child: _TabLabel(
                  icon: Icons.group_outlined,
                  label: l10n.users,
                ),
              ),
              Tab(
                child: _TabLabel(
                  icon: Icons.inventory_2_outlined,
                  label: l10n.products,
                ),
              ),
              Tab(
                child: _TabLabel(
                  icon: Icons.receipt_long_outlined,
                  label: l10n.orders,
                ),
              ),
            ],
          ),
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  stats.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (error, _) => AppErrorState(
                      message: friendlyError(error),
                      onRetry: () => ref.invalidate(adminStatsProvider),
                    ),
                    data: (value) => Padding(
                      padding: const EdgeInsets.all(AppSpace.md),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _Stat(
                            label: l10n.users,
                            value: '${value['total_users'] ?? 0}',
                          ),
                          _Stat(
                            label: l10n.products,
                            value: '${value['total_products'] ?? 0}',
                          ),
                          _Stat(
                            label: l10n.orders,
                            value: '${value['total_orders'] ?? 0}',
                          ),
                          _Stat(
                            label: tr(ref, 'Revenue', 'รายได้'),
                            value: NumberFormat.currency(
                              locale: moneyLocale(ref),
                              symbol: '\u0E3F',
                            ).format(value['total_revenue'] ?? 0),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: TextField(
                      controller: searchController,
                      onChanged: (value) => setState(() => query = value.trim()),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: l10n.search,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: l10n.cancel,
                                onPressed: () {
                                  searchController.clear();
                                  setState(() => query = '');
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          body: TabBarView(
            children: [
              users.when(
                loading: _loading,
                error: (error, _) => AppErrorState(
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(adminUsersProvider),
                ),
                data: (items) => _usersTab(
                  context,
                  items.where(_matchesUser).toList(),
                  mutation,
                ),
              ),
              products.when(
                loading: _loading,
                error: (error, _) => AppErrorState(
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(adminProductsProvider),
                ),
                data: (items) => _productsTab(
                  context,
                  items.where(_matchesProduct).toList(),
                  mutation,
                ),
              ),
              orders.when(
                loading: _loading,
                error: (error, _) => AppErrorState(
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(adminOrdersProvider),
                ),
                data: (items) => _ordersTab(items.where(_matchesOrder).toList()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _loading() => const Center(child: CircularProgressIndicator());

  bool _matches(String value) => query.isEmpty || value.toLowerCase().contains(query.toLowerCase());

  bool _matchesUser(UserModel user) {
    return _matches('${user.fullName} ${user.email} ${user.role.join(' ')}');
  }

  bool _matchesProduct(ProductModel product) {
    return _matches(
      '${product.name} ${product.sellerName} ${product.category}',
    );
  }

  bool _matchesOrder(OrderModel order) {
    return _matches('${order.id} ${order.customerName} ${order.status}');
  }

  Widget _usersTab(
    BuildContext context,
    List<UserModel> items,
    AdminMutationState mutation,
  ) {
    final l10n = AppLocalizations.of(context);
    if (items.isEmpty) {
      return _emptyList(
        l10n.noResults,
        () async => ref.refresh(adminUsersProvider.future),
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminUsersProvider.future),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        itemCount: items.length,
        itemBuilder: (_, index) {
          final user = items[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                child: ClipOval(
                  child: user.profileImage?.isNotEmpty == true
                      ? AppProductImage(
                          image: user.profileImage!,
                          width: 40,
                          height: 40,
                        )
                      : Text(user.initials),
                ),
              ),
              title: Text(
                user.fullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${user.email}\n'
                '${user.role.map((role) => roleLabel(ref, role)).join(', ')}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: true,
              trailing: user.isAdmin
                  ? Chip(label: Text(roleLabel(ref, 'admin')))
                  : IconButton.filledTonal(
                      tooltip: user.sellerStatus == 'pending'
                          ? tr(ref, 'Approve seller', 'อนุมัติผู้ขาย')
                          : user.banned
                              ? tr(ref, 'Unban user', 'ปลดแบนผู้ใช้')
                              : tr(ref, 'Ban user', 'แบนผู้ใช้'),
                      onPressed: mutation.isRunning
                          ? null
                          : () async {
                              if (user.sellerStatus == 'pending') {
                                await ref
                                    .read(adminMutationProvider.notifier)
                                    .approveSeller(user.id);
                                return;
                              }
                              await _confirmBan(context, user);
                            },
                      icon: Icon(
                        user.sellerStatus == 'pending'
                            ? Icons.verified_outlined
                            : user.banned
                                ? Icons.lock_open
                                : Icons.block,
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget _productsTab(
    BuildContext context,
    List<ProductModel> items,
    AdminMutationState mutation,
  ) {
    final l10n = AppLocalizations.of(context);
    if (items.isEmpty) {
      return _emptyList(
        l10n.noResults,
        () async => ref.refresh(adminProductsProvider.future),
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminProductsProvider.future),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        itemCount: items.length,
        itemBuilder: (_, index) {
          final product = items[index];
          return Card(
            child: ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AppProductImage(
                  image: product.mainImage,
                  width: 56,
                  height: 56,
                ),
              ),
              title: Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${product.sellerName} - '
                '${NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F').format(product.price)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: IconButton(
                tooltip: l10n.delete,
                onPressed:
                    mutation.isRunning ? null : () => _confirmDeleteProduct(context, product.id),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _ordersTab(List<OrderModel> items) {
    final l10n = AppLocalizations.of(context);
    if (items.isEmpty) {
      return _emptyList(
        l10n.noResults,
        () async => ref.refresh(adminOrdersProvider.future),
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminOrdersProvider.future),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.md),
        itemCount: items.length,
        itemBuilder: (_, index) {
          final order = items[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.customerName),
                  Text(
                    '${order.items.length} ${tr(ref, 'items', 'รายการ')} - '
                    '${NumberFormat.currency(locale: moneyLocale(ref), symbol: '\u0E3F').format(order.totalBaht)}',
                  ),
                  Chip(
                    label: Text(orderStatusLabel(ref, order.status)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _emptyList(
    String title,
    Future<void> Function() onRefresh,
  ) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 360,
            child: AppEmptyState(
              icon: Icons.search_off_rounded,
              title: title,
              message: tr(
                ref,
                'Try another search or pull down to refresh.',
                'ลองค้นหาคำอื่นหรือดึงลงเพื่อรีเฟรช',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmBan(BuildContext context, UserModel user) async {
    final l10n = AppLocalizations.of(context);
    final shouldChange = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'confirm-admin-user-access'),
      builder: (dialogContext) => AlertDialog(
        title: Text(user.banned ? l10n.unbanUserTitle : l10n.banUserTitle),
        content: Text(user.banned ? l10n.unbanUserMessage : l10n.banUserMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              user.banned ? tr(ref, 'Unban', 'ปลดแบน') : tr(ref, 'Ban', 'แบน'),
            ),
          ),
        ],
      ),
    );
    if (shouldChange != true || !mounted) return;
    await ref.read(adminMutationProvider.notifier).setBanned(user.id, banned: !user.banned);
  }

  Future<void> _confirmDeleteProduct(
    BuildContext context,
    String productId,
  ) async {
    final l10n = AppLocalizations.of(context);
    final shouldDelete = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'confirm-admin-product-delete'),
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteProductTitle),
        content: Text(l10n.deleteProductMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;
    await ref.read(adminMutationProvider.notifier).deleteProduct(productId);
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18),
        AppSpace.gapSm,
        Flexible(
          child: Text(label, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}
