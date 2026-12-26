import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_flash_sales_tab.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_lists.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_questions_tab.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_refunds_tab.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_reports_tab.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_returns_tab.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_support_tab.dart';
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
          .shopNewsRemoved => l10n.adminShopNewsRemoved,
          null => null,
        };
        if (message != null) messenger.show(context, message);
      }
    });
    final busy = ref.watch(adminMutationProvider.select((mutation) => mutation.isRunning));

    return DefaultTabController(
      length: 9,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(l10n.adminDashboard),
          actions: [
            IconButton(
              tooltip: l10n.refresh,
              onPressed: busy ? null : () => refreshAdmin(ref),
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
                  const AdminStatsHeader(),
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
            // Each list loads when its tab opens.
            children: [
              Consumer(
                builder: (context, ref, _) => ref
                    .watch(adminUsersProvider)
                    .when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (error, _) => AppErrorState(
                        message: friendlyError(error, context.l10n),
                        onRetry: () => ref.invalidate(adminUsersProvider),
                      ),
                      data: (page) => AdminUsersList(page: page),
                    ),
              ),
              Consumer(
                builder: (context, ref, _) => ref
                    .watch(adminProductsProvider)
                    .when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (error, _) => AppErrorState(
                        message: friendlyError(error, context.l10n),
                        onRetry: () => ref.invalidate(adminProductsProvider),
                      ),
                      data: (page) => AdminProductsList(page: page),
                    ),
              ),
              Consumer(
                builder: (context, ref, _) => ref
                    .watch(adminOrdersProvider)
                    .when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (error, _) => AppErrorState(
                        message: friendlyError(error, context.l10n),
                        onRetry: () => ref.invalidate(adminOrdersProvider),
                      ),
                      data: (page) => AdminOrdersList(page: page),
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
}

/// The totals above the tabs.
@visibleForTesting
class AdminStatsHeader extends ConsumerWidget {
  const AdminStatsHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final locale = ref.watch(moneyLocaleProvider);
    final stats = ref.watch(adminStatsProvider);
    return stats.when(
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
            AdminStat(label: l10n.products, value: '${value['total_products'] ?? 0}', accent: true),
            AdminStat(label: l10n.orders, value: '${value['total_orders'] ?? 0}'),
            AdminStat(
              label: context.l10n.revenue,
              value: ((value['total_revenue'] ?? 0) as num).asCurrency(locale),
              accent: true,
            ),
          ],
        ),
      ),
    );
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
