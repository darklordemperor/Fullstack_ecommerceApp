import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Products, orders and revenue of the shop, for its owner.
class SellerStatsHeader extends ConsumerWidget {
  const SellerStatsHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(moneyLocaleProvider);
    final stats = ref.watch(sellerStatsProvider);
    return stats.when(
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
            SellerStatCard(label: context.l10n.products, value: '${s['total_products'] ?? 0}'),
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
