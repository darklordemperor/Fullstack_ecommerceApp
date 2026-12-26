import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_user_status_filter_bar.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The accounts, a page at a time, with the status filter on top.
class AdminUsersList extends ConsumerWidget {
  const AdminUsersList({super.key, required this.page});

  final PagedList<UserModel> page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = page.items;
    final mutation = ref.watch(adminMutationProvider);
    final footer = AppLoadMoreFooter(
      hasMore: page.hasMore,
      loading: page.loadingMore,
      failed: page.loadMoreFailed,
      onLoadMore: () => ref.read(adminUsersProvider.notifier).loadMore(),
    );
    if (items.isEmpty) {
      return AdminEmptyList(
        onRefresh: () async => ref.refresh(adminUsersProvider.future),
        footer: footer,
        header: const AdminUserStatusFilterBar(),
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminUsersProvider.future),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        itemCount: items.length + 2,
        itemBuilder: (_, index) {
          if (index == 0) return const AdminUserStatusFilterBar();
          if (index == items.length + 1) return footer;
          final user = items[index - 1];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                child: ClipOval(
                  child: user.profileImage?.isNotEmpty == true
                      ? AppProductImage(image: user.profileImage!, width: 40, height: 40)
                      : Text(user.initials),
                ),
              ),
              title: Text(user.fullName, maxLines: 1, overflow: .ellipsis),
              subtitle: Text(
                '${user.email}\n'
                '${user.role.map((role) => roleLabel(context, role)).join(', ')}',
                maxLines: 2,
                overflow: .ellipsis,
              ),
              isThreeLine: true,
              trailing: user.isAdmin
                  ? Chip(label: Text(roleLabel(context, 'admin')))
                  : IconButton.filledTonal(
                      tooltip: switch (user) {
                        _ when user.sellerStatus == 'pending' => context.l10n.approveSeller,
                        _ when user.banned => context.l10n.unbanUser,
                        _ => context.l10n.banUser,
                      },
                      onPressed: mutation.isRunning
                          ? null
                          : () async {
                              if (user.sellerStatus == 'pending') {
                                await ref
                                    .read(adminMutationProvider.notifier)
                                    .approveSeller(user.id);
                                return;
                              }
                              await _confirmBan(context, ref, user);
                            },
                      icon: Icon(switch (user) {
                        _ when user.sellerStatus == 'pending' => Icons.verified_outlined,
                        _ when user.banned => Icons.lock_open,
                        _ => Icons.block,
                      }),
                    ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmBan(BuildContext context, WidgetRef ref, UserModel user) async {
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
            // Banning is destructive; restoring access is not.
            style: user.banned ? null : dialogContext.visuals.dangerButtonStyle,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(user.banned ? l10n.unban : l10n.ban),
          ),
        ],
      ),
    );
    if (shouldChange != true || !context.mounted) return;
    await ref.read(adminMutationProvider.notifier).setBanned(user.id, banned: !user.banned);
  }
}

/// Every shop's products, a page at a time.
class AdminProductsList extends ConsumerWidget {
  const AdminProductsList({super.key, required this.page});

  final PagedList<ProductModel> page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = page.items;
    final locale = ref.watch(moneyLocaleProvider);
    final l10n = AppLocalizations.of(context);
    final mutation = ref.watch(adminMutationProvider);
    final footer = AppLoadMoreFooter(
      hasMore: page.hasMore,
      loading: page.loadingMore,
      failed: page.loadMoreFailed,
      onLoadMore: () => ref.read(adminProductsProvider.notifier).loadMore(),
    );
    if (items.isEmpty) {
      return AdminEmptyList(
        onRefresh: () async => ref.refresh(adminProductsProvider.future),
        footer: footer,
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminProductsProvider.future),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        itemCount: items.length + 1,
        itemBuilder: (_, index) {
          if (index == items.length) return footer;
          final product = items[index];
          return Card(
            child: ListTile(
              leading: ClipRRect(
                borderRadius: const BorderRadius.all(.circular(8)),
                child: AppProductImage(image: product.mainImage, width: 56, height: 56),
              ),
              title: Text(product.name, maxLines: 1, overflow: .ellipsis),
              subtitle: Text(
                '${product.sellerName} - '
                '${product.price.asCurrency(locale)}',
                maxLines: 2,
                overflow: .ellipsis,
              ),
              trailing: IconButton(
                tooltip: l10n.delete,
                onPressed: mutation.isRunning
                    ? null
                    : () => _confirmDeleteProduct(context, ref, product.id),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteProduct(BuildContext context, WidgetRef ref, String productId) async {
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
            style: dialogContext.visuals.dangerButtonStyle,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !context.mounted) return;
    await ref.read(adminMutationProvider.notifier).deleteProduct(productId);
  }
}

/// Every shop's orders, a page at a time.
class AdminOrdersList extends ConsumerWidget {
  const AdminOrdersList({super.key, required this.page});

  final PagedList<OrderModel> page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = page.items;
    final locale = ref.watch(moneyLocaleProvider);
    final footer = AppLoadMoreFooter(
      hasMore: page.hasMore,
      loading: page.loadingMore,
      failed: page.loadMoreFailed,
      onLoadMore: () => ref.read(adminOrdersProvider.notifier).loadMore(),
    );
    if (items.isEmpty) {
      return AdminEmptyList(
        onRefresh: () async => ref.refresh(adminOrdersProvider.future),
        footer: footer,
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminOrdersProvider.future),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.md),
        itemCount: items.length + 1,
        itemBuilder: (_, index) {
          if (index == items.length) return footer;
          final order = items[index];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.md),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(order.customerName),
                  Text(
                    context.l10n.joinedFacts(
                      context.l10n.itemCount(order.items.length),
                      order.totalBaht.asCurrency(locale),
                    ),
                  ),
                  AppSpace.gapXs,
                  AppOrderStatusBadge(status: order.status),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// What an empty list shows; it can still be pulled down.
class AdminEmptyList extends StatelessWidget {
  const AdminEmptyList({super.key, required this.onRefresh, required this.footer, this.header});

  final AsyncCallback onRefresh;
  final Widget footer;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (header != null)
            Padding(padding: const EdgeInsets.only(left: 12, top: 4, right: 12), child: header),
          SizedBox(
            height: 360,
            child: AppEmptyState(
              icon: Icons.search_off_rounded,
              title: context.l10n.noResults,
              message: context.l10n.tryAnotherSearchOrPullDown,
            ),
          ),
          footer,
        ],
      ),
    );
  }
}
