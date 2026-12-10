import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class SellerInventoryLedgerTab extends ConsumerWidget {
  const SellerInventoryLedgerTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movements = ref.watch(sellerInventoryMovementsProvider);
    final l10n = context.l10n;
    return movements.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppErrorState(
        message: friendlyError(error),
        onRetry: () => ref.invalidate(sellerInventoryMovementsProvider),
      ),
      data: (page) {
        if (page.items.isEmpty) {
          return AppEmptyState(
            icon: Icons.swap_vert_circle_outlined,
            title: l10n.noInventoryMovements,
            message: l10n.inventoryMovementEmptyMessage,
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.refresh(sellerInventoryMovementsProvider.future),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
            itemCount: page.items.length,
            separatorBuilder: (_, _) => AppSpace.gapSm,
            itemBuilder: (_, index) => InventoryMovementCard(
              productName: page.items[index].productName,
              type: page.items[index].type,
              delta: page.items[index].delta,
              createdAt: page.items[index].createdAt,
            ),
          ),
        );
      },
    );
  }
}

@visibleForTesting
class InventoryMovementCard extends StatelessWidget {
  const InventoryMovementCard({
    super.key,
    required this.productName,
    required this.type,
    required this.delta,
    this.createdAt,
  });

  final String productName;
  final String type;
  final int delta;
  final DateTime? createdAt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localTime = createdAt?.toLocal();
    final deltaText = delta > 0 ? '+$delta' : '$delta';
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            delta > 0
                ? Icons.add_rounded
                : delta < 0
                    ? Icons.remove_rounded
                    : Icons.check_rounded,
          ),
        ),
        title: Text(productName),
        subtitle: Text(
          [
            l10n.inventoryMovementType(type),
            if (localTime != null)
              DateFormat.yMMMd(
                Localizations.localeOf(context).toLanguageTag(),
              ).add_jm().format(localTime),
          ].join(' • '),
        ),
        trailing: Semantics(
          label: l10n.inventoryDelta(deltaText),
          child: Text(
            deltaText,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: delta > 0
                      ? Colors.green
                      : delta < 0
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      ),
    );
  }
}
