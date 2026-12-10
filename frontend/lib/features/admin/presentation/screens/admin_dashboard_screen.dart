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
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_support_tab.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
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
  static const searchDebounce = Duration(milliseconds: 350);

  late final searchController = TextEditingController(text: ref.read(adminSearchProvider));
  Timer? searchTimer;

  @override
  void dispose() {
    searchTimer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  void _searchChanged(String value) {
    setState(() {}); // shows or hides the clear button
    searchTimer?.cancel();
    searchTimer = Timer(
      searchDebounce,
      () => ref.read(adminSearchProvider.notifier).apply(value),
    );
  }

  void _clearSearch() {
    searchTimer?.cancel();
    searchController.clear();
    setState(() {});
    ref.read(adminSearchProvider.notifier).apply('');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(adminMutationProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        ref
            .read(appMessengerProvider)
            .show(context, friendlyError(next.error ?? StateError('Admin action failed')));
      }
    });
    ref.listen(adminModerationProvider, (previous, next) {
      final messenger = ref.read(appMessengerProvider);
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        messenger.show(context, friendlyError(next.error ?? StateError('Admin action failed')));
      }
      if (next.successSerial != (previous?.successSerial ?? 0)) {
        final message = switch (next.lastAction) {
          AdminModerationAction.ticketReplied => l10n.adminReplySent,
          AdminModerationAction.ticketUpdated => l10n.adminTicketSaved,
          AdminModerationAction.refundApproved => l10n.adminRefundApproved,
          AdminModerationAction.refundRejected => l10n.adminRefundRejected,
          AdminModerationAction.refundRechecked => l10n.adminRefundRecheckScheduled,
          AdminModerationAction.questionRemoved => l10n.adminQuestionRemoved,
          AdminModerationAction.flashSaleCancelled => l10n.flashSaleCancelledMessage,
          AdminModerationAction.reportsDismissed => l10n.adminReportsDismissed,
          AdminModerationAction.reviewRemoved => l10n.adminReviewRemoved,
          AdminModerationAction.reviewPhotoRemoved => l10n.adminReviewPhotoRemoved,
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
      length: 8,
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
                child: AdminTabLabel(
                  icon: Icons.group_outlined,
                  label: l10n.users,
                ),
              ),
              Tab(
                child: AdminTabLabel(
                  icon: Icons.inventory_2_outlined,
                  label: l10n.products,
                ),
              ),
              Tab(
                child: AdminTabLabel(
                  icon: Icons.receipt_long_outlined,
                  label: l10n.orders,
                ),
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
                child: AdminTabLabel(
                  icon: Icons.bolt_outlined,
                  label: l10n.sellerFlashSalesTab,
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
                          AdminStat(
                            label: l10n.users,
                            value: '${value['total_users'] ?? 0}',
                          ),
                          AdminStat(
                            label: l10n.products,
                            value: '${value['total_products'] ?? 0}',
                            accent: true,
                          ),
                          AdminStat(
                            label: l10n.orders,
                            value: '${value['total_orders'] ?? 0}',
                          ),
                          AdminStat(
                            label: context.l10n.revenue,
                            value:
                                ((value['total_revenue'] ?? 0) as num).asCurrency(moneyLocale(ref)),
                            accent: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: TextField(
                      controller: searchController,
                      onChanged: _searchChanged,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(adminSearchMaxLength),
                      ],
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: l10n.search,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: searchController.text.isEmpty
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
                  message: friendlyError(error),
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
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(adminProductsProvider),
                ),
                data: (page) => _productsTab(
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
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(adminOrdersProvider),
                ),
                data: (page) => _ordersTab(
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
                '${user.role.map((role) => roleLabel(context, role)).join(', ')}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              isThreeLine: true,
              trailing: user.isAdmin
                  ? Chip(label: Text(roleLabel(context, 'admin')))
                  : IconButton.filledTonal(
                      tooltip: user.sellerStatus == 'pending'
                          ? context.l10n.approveSeller
                          : user.banned
                              ? context.l10n.unbanUser
                              : context.l10n.banUser,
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
                '${product.price.asCurrency(moneyLocale(ref))}',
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

  Widget _ordersTab(List<OrderModel> items, Widget footer) {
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.customerName),
                  Text(
                    '${context.l10n.itemCount(order.items.length)} · '
                    '${order.totalBaht.asCurrency(moneyLocale(ref))}',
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

  Widget _emptyList(
    String title,
    Future<void> Function() onRefresh,
    Widget footer, {
    Widget? header,
  }) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: header,
            ),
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
            style: user.banned ? null : context.visuals.dangerButtonStyle,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              user.banned ? context.l10n.unban : context.l10n.ban,
            ),
          ),
        ],
      ),
    );
    if (shouldChange != true || !context.mounted) return;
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
            style: context.visuals.dangerButtonStyle,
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
              label: Text(
                switch (status) {
                  AdminUserStatus.all => l10n.userStatusAll,
                  AdminUserStatus.active => l10n.userStatusActive,
                  AdminUserStatus.banned => l10n.userStatusBanned,
                  AdminUserStatus.admin => l10n.userStatusAdmins,
                },
              ),
              selected: status == selected,
              onSelected: (_) => ref.read(adminUserStatusFilterProvider.notifier).select(status),
            ),
        ],
      ),
    );
  }
}
