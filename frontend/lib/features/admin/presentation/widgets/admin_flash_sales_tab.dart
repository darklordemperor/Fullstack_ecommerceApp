import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/widgets/admin_moderation_widgets.dart';
import 'package:ecommerce_frontend/features/flash_sale/presentation/widgets/seller_flash_sales_tab.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Every seller's flash sales by status, with audited cancel.
class AdminFlashSalesTab extends ConsumerWidget {
  const AdminFlashSalesTab({super.key});

  Future<void> _cancel(BuildContext context, WidgetRef ref, String saleId) async {
    final l10n = context.l10n;
    final confirmed = await AdminConfirmDialog.show(
      context,
      routeName: 'confirm-admin-flash-sale-cancel',
      title: l10n.adminCancelFlashSaleTitle,
      message: l10n.adminCancelFlashSaleMessage,
      confirmLabel: l10n.cancelFlashSale,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(adminModerationProvider.notifier).cancelFlashSale(saleId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sales = ref.watch(adminFlashSalesProvider);
    final filter = ref.watch(adminFlashSaleStatusFilterProvider);
    final busy = ref.watch(adminModerationProvider.select((state) => state.isRunning));
    final header = AdminFilterChips(
      options: AdminFlashSaleFilter.values,
      keyPrefix: 'admin-flash-sale-filter',
      labels: [
        for (final option in AdminFlashSaleFilter.values)
          switch (option) {
            AdminFlashSaleFilter.all => l10n.adminFilterAll,
            AdminFlashSaleFilter.active => l10n.flashSaleStatusActive,
            AdminFlashSaleFilter.scheduled => l10n.flashSaleStatusScheduled,
            AdminFlashSaleFilter.ended => l10n.flashSaleStatusEnded,
            AdminFlashSaleFilter.cancelled => l10n.flashSaleStatusCancelled,
          },
      ],
      selected: filter,
      onSelected: (option) => ref.read(adminFlashSaleStatusFilterProvider.notifier).select(option),
    );
    return sales.when(
      loading: () => const AppSkeletonList(),
      error: (error, _) => AppErrorState(
        message: friendlyError(error),
        onRetry: () => ref.invalidate(adminFlashSalesProvider),
      ),
      data: (page) => AdminModerationList(
        header: header,
        emptyTitle: l10n.noAdminFlashSales,
        onRefresh: () => ref.refresh(adminFlashSalesProvider.future),
        footer: AppLoadMoreFooter(
          hasMore: page.hasMore,
          loading: page.loadingMore,
          failed: page.loadMoreFailed,
          onLoadMore: () => ref.read(adminFlashSalesProvider.notifier).loadMore(),
        ),
        children: [
          for (final sale in page.items)
            SellerFlashSaleCard(
              key: AppWidgetKeys.adminFlashSaleCard(sale.id),
              id: sale.id,
              productName: sale.productName,
              status: sale.status,
              discountPercent: sale.discountPercent,
              soldUnits: sale.soldUnits,
              quantityLimit: sale.quantityLimit,
              perCustomerLimit: sale.perCustomerLimit,
              startsAt: sale.startsAt,
              endsAt: sale.endsAt,
              onCancel: sale.canCancel && !busy ? () => _cancel(context, ref, sale.id) : null,
            ),
        ],
      ),
    );
  }
}
