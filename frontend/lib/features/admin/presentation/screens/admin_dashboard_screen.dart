import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_flash_sales_tab.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_questions_tab.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_refunds_tab.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_reports_tab.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_returns_tab.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_support_tab.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  /// How long typing pauses before the lists are searched on the server.
  static const searchDebounce = Duration(milliseconds: 150);

  late final searchController = TextEditingController(text: ref.read(adminSearchProvider));
  late bool hasQuery = searchController.text.isNotEmpty; // shows the clear button
  Timer? searchTimer;

  @override
  void dispose() {
    searchTimer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  void _searchChanged(String value) {
    setState(() => hasQuery = value.isNotEmpty);
    searchTimer?.cancel();
    searchTimer = Timer(searchDebounce, () => ref.read(adminSearchProvider.notifier).apply(value));
  }

  void _clearSearch() {
    searchTimer?.cancel();
    searchController.clear();
    setState(() => hasQuery = false);
    ref.read(adminSearchProvider.notifier).apply('');
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(moneyLocaleProvider);
    final l10n = AppLocalizations.of(context);
    ref.listen(adminMutationProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        ref
            .read(appMessengerProvider)
            .show(
              context,
              friendlyError(next.error ?? StateError('Admin action failed'), context.l10n),
            );
      }
    });
    ref.listen(adminModerationProvider, (previous, next) {
      final messenger = ref.read(appMessengerProvider);
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        messenger.show(
          context,
          friendlyError(next.error ?? StateError('Admin action failed'), context.l10n),
        );
      }
      if (next.successSerial != (previous?.successSerial ?? 0)) {
        final message = switch (next.lastAction) {
          .ticketReplied => l10n.adminReplySent,
          .ticketUpdated => l10n.adminTicketSaved,
          .refundApproved => l10n.adminRefundApproved,
          .refundRejected => l10n.adminRefundRejected,
          .refundRechecked => l10n.adminRefundRecheckScheduled,
          .questionRemoved => l10n.adminQuestionRemoved,
          .flashSaleCancelled => l10n.flashSaleCancelledMessage,
          .reportsDismissed => l10n.adminReportsDismissed,
          .reviewRemoved => l10n.adminReviewRemoved,
          .reviewPhotoRemoved => l10n.adminReviewPhotoRemoved,
          .reviewReplyRemoved => l10n.adminReviewReplyRemoved,
          .chatMessageRemoved => l10n.adminChatMessageRemoved,
          null => null,
        };
        if (message != null) messenger.show(context, message);
      }
    });
    final stats = ref.watch(adminStatsProvider);
    final users = ref.watch(adminUsersProvider);
    final products = ref.watch(adminProductsProvider);
    final orders = ref.watch(adminOrdersProvider);
    final mutation = ref.watch(adminMutationProvider);

    return DefaultTabController(
      length: 9,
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
                child: AdminTabLabel(icon: Icons.group_outlined, label: l10n.users),
              ),
              Tab(
                child: AdminTabLabel(icon: Icons.inventory_2_outlined, label: l10n.products),
              ),
              Tab(
                child: AdminTabLabel(icon: Icons.receipt_long_outlined, label: l10n.orders),
              ),
              Tab(
                child: AdminTabLabel(
                  icon: Icons.support_agent_outlined,
                  label: l10n.adminSupportTab,
                ),
              ),
              Tab(
                child: AdminTabLabel(
                  icon: Icons.currency_exchange_rounded,
                  label: l10n.adminRefundsTab,
                ),
              ),
              Tab(
                child: AdminTabLabel(
                  icon: Icons.question_answer_outlined,
                  label: l10n.adminQuestionsTab,
                ),
              ),
              Tab(
                child: AdminTabLabel(
                  icon: Icons.outlined_flag_rounded,
                  label: l10n.adminReportsTab,
                ),
              ),
              Tab(
                child: AdminTabLabel(icon: Icons.bolt_outlined, label: l10n.sellerFlashSalesTab),
              ),
              Tab(
                child: AdminTabLabel(
                  icon: Icons.assignment_return_outlined,
                  label: l10n.returnsTitle,
                ),
              ),
            ],
          ),
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: Column(
                mainAxisSize: .min,
                children: [
                  stats.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (error, _) => AppErrorState(
                      message: friendlyError(error, context.l10n),
                      onRetry: () => ref.invalidate(adminStatsProvider),
                    ),
                    data: (value) => Padding(
                      padding: const EdgeInsets.all(AppSpace.md),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          AdminStat(label: l10n.users, value: '${value['total_users'] ?? 0}'),
                          AdminStat(
                            label: l10n.products,
                            value: '${value['total_products'] ?? 0}',
                            accent: true,
                          ),
                          AdminStat(label: l10n.orders, value: '${value['total_orders'] ?? 0}'),
                          AdminStat(
                            label: context.l10n.revenue,
                            value: ((value['total_revenue'] ?? 0) as num).asCurrency(locale),
                            accent: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
                    child: TextField(
                      controller: searchController,
                      onChanged: _searchChanged,
                      inputFormatters: [LengthLimitingTextInputFormatter(adminSearchMaxLength)],
                      textInputAction: .search,
                      decoration: InputDecoration(
                        hintText: l10n.search,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: !hasQuery
                            ? null
                            : IconButton(
                                tooltip: l10n.cancel,
                                onPressed: _clearSearch,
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
                  message: friendlyError(error, context.l10n),
                  onRetry: () => ref.invalidate(adminUsersProvider),
                ),
                data: (page) => _usersTab(
                  context,
                  page.items,
                  mutation,
                  AppLoadMoreFooter(
                    hasMore: page.hasMore,
                    loading: page.loadingMore,
                    failed: page.loadMoreFailed,
                    onLoadMore: () => ref.read(adminUsersProvider.notifier).loadMore(),
                  ),
                ),
              ),
              products.when(
                loading: _loading,
                error: (error, _) => AppErrorState(
                  message: friendlyError(error, context.l10n),
                  onRetry: () => ref.invalidate(adminProductsProvider),
                ),
                data: (page) => _productsTab(
                  locale,
                  context,
                  page.items,
                  mutation,
                  AppLoadMoreFooter(
                    hasMore: page.hasMore,
                    loading: page.loadingMore,
                    failed: page.loadMoreFailed,
                    onLoadMore: () => ref.read(adminProductsProvider.notifier).loadMore(),
                  ),
                ),
              ),
              orders.when(
                loading: _loading,
                error: (error, _) => AppErrorState(
                  message: friendlyError(error, context.l10n),
                  onRetry: () => ref.invalidate(adminOrdersProvider),
                ),
                data: (page) => _ordersTab(
                  locale,
                  page.items,
                  AppLoadMoreFooter(
                    hasMore: page.hasMore,
                    loading: page.loadingMore,
                    failed: page.loadMoreFailed,
                    onLoadMore: () => ref.read(adminOrdersProvider.notifier).loadMore(),
                  ),
                ),
              ),
              const AdminSupportTab(),
              const AdminRefundsTab(),
              const AdminQuestionsTab(),
              const AdminReportsTab(),
              const AdminFlashSalesTab(),
              const AdminReturnsTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _loading() => const Center(child: CircularProgressIndicator());

  Widget _usersTab(
    BuildContext context,
    List<UserModel> items,
    AdminMutationState mutation,
    Widget footer,
  ) {
    final l10n = AppLocalizations.of(context);
    if (items.isEmpty) {
      return _emptyList(
        l10n.noResults,
        () async => ref.refresh(adminUsersProvider.future),
        footer,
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
                              await _confirmBan(context, user);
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

  Widget _productsTab(
    String locale,
    BuildContext context,
    List<ProductModel> items,
    AdminMutationState mutation,
    Widget footer,
  ) {
    final l10n = AppLocalizations.of(context);
    if (items.isEmpty) {
      return _emptyList(
        l10n.noResults,
        () async => ref.refresh(adminProductsProvider.future),
        footer,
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
                    : () => _confirmDeleteProduct(context, product.id),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _ordersTab(String locale, List<OrderModel> items, Widget footer) {
    final l10n = AppLocalizations.of(context);
    if (items.isEmpty) {
      return _emptyList(
        l10n.noResults,
        () async => ref.refresh(adminOrdersProvider.future),
        footer,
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

  Widget _emptyList(String title, AsyncCallback onRefresh, Widget footer, {Widget? header}) {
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
              title: title,
              message: context.l10n.tryAnotherSearchOrPullDown,
            ),
          ),
          footer,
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

  Future<void> _confirmDeleteProduct(BuildContext context, String productId) async {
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

@visibleForTesting
class AdminTabLabel extends StatelessWidget {
  const AdminTabLabel({super.key, required this.icon, required this.label});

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
class AdminStat extends StatelessWidget {
  const AdminStat({super.key, required this.label, required this.value, this.accent = false});

  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: AppStatTile(label: label, value: value, accent: accent),
    );
  }
}

/// Chips narrowing the admin user list by account status. The server
/// applies the status before paging, so every page is filtered.
class AdminUserStatusFilterBar extends ConsumerWidget {
  const AdminUserStatusFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selected = ref.watch(adminUserStatusFilterProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        children: [
          for (final status in AdminUserStatus.values)
            ChoiceChip(
              key: AppWidgetKeys.adminUserStatus(status.apiValue),
              label: Text(switch (status) {
                .all => l10n.userStatusAll,
                .active => l10n.userStatusActive,
                .banned => l10n.userStatusBanned,
                .admin => l10n.userStatusAdmins,
              }),
              selected: status == selected,
              onSelected: (_) => ref.read(adminUserStatusFilterProvider.notifier).select(status),
            ),
        ],
      ),
    );
  }
}
