import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_moderation_widgets.dart';
import 'package:ecommerce_frontend/features/returns/presentation/widgets/return_widgets.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Every shop's returns, read only: the shops and customers act on them in
/// their own screens, and a refund return's money moves through the Refunds
/// tab. Open returns come oldest update first so stuck ones lead.
class AdminReturnsTab extends ConsumerWidget {
  const AdminReturnsTab({super.key});

  static String _filterLabel(AppLocalizations l10n, AdminReturnFilter filter) => switch (filter) {
    .open => l10n.adminReturnsOpen,
    .closed => l10n.adminReturnsClosed,
    .all => l10n.returnShowAll,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final returns = ref.watch(adminReturnsProvider);
    final filter = ref.watch(adminReturnStatusFilterProvider);
    final moneyLocale = ref.watch(moneyLocaleProvider);
    final header = AdminFilterChips(
      options: AdminReturnFilter.values,
      keyPrefix: 'admin-return-filter',
      labels: [for (final option in AdminReturnFilter.values) _filterLabel(l10n, option)],
      selected: filter,
      onSelected: (option) => ref.read(adminReturnStatusFilterProvider.notifier).select(option),
    );
    return returns.when(
      loading: () => const AppSkeletonList(),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, l10n),
        onRetry: () => ref.invalidate(adminReturnsProvider),
      ),
      data: (page) => AdminModerationList(
        header: header,
        emptyTitle: l10n.noAdminReturns,
        onRefresh: () => ref.refresh(adminReturnsProvider.future),
        footer: AppLoadMoreFooter(
          hasMore: page.hasMore,
          loading: page.loadingMore,
          failed: page.loadMoreFailed,
          onLoadMore: () => ref.read(adminReturnsProvider.notifier).loadMore(),
        ),
        children: [
          for (final request in page.items)
            ReturnCard(
              key: AppWidgetKeys.adminReturnCard(request.id),
              title: l10n.joinedFacts(
                l10n.returnOrderShort(_shortId(request.orderId)),
                (request.orderTotalSatang / 100).asCurrency(moneyLocale),
              ),
              subtitle: l10n.joinedFacts(
                returnKindLabel(l10n, request.kind),
                returnReasonLabel(l10n, request.reason),
              ),
              status: returnStatusLabel(l10n, request.status),
              open: request.status.isOpen,
              details: [
                l10n.adminReturnParties(request.customerName, request.shopName),
                if (request.partial && request.items.isNotEmpty)
                  l10n.returnPartOfOrder(request.items.map((item) => item.label).join(', ')),
                if (request.kind == .refund && request.refundSatang > 0)
                  l10n.returnRefundAmount((request.refundSatang / 100).asCurrency(moneyLocale)),
                if (request.note.isNotEmpty) request.note,
                if (request.sellerNote.isNotEmpty) l10n.returnShopNote(request.sellerNote),
                if (request.returnTracking.isNotEmpty)
                  '${request.returnCarrier} ${request.returnTracking}',
                if (request.replacementTracking.isNotEmpty)
                  '${request.replacementCarrier} ${request.replacementTracking}',
                if (request.restockedAt != null) l10n.returnRestockedNote,
              ],
              photos: request.photos,
              actions: const [],
            ),
        ],
      ),
    );
  }

  static String _shortId(String orderId) =>
      orderId.length > 8 ? orderId.substring(orderId.length - 8) : orderId;
}
