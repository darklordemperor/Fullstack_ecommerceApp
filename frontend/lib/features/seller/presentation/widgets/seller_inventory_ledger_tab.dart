import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/inventory_movement.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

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
            separatorBuilder: (_, __) => AppSpace.gapSm,
            itemBuilder: (_, index) => _MovementCard(
              movement: page.items[index],
            ),
          ),
        );
      },
    );
  }
}

class _MovementCard extends StatelessWidget {
  const _MovementCard({required this.movement});

  final InventoryMovement movement;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final createdAt = movement.createdAt?.toLocal();
    final delta = movement.delta > 0 ? '+${movement.delta}' : '${movement.delta}';
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(
            movement.delta > 0
                ? Icons.add_rounded
                : movement.delta < 0
                    ? Icons.remove_rounded
                    : Icons.check_rounded,
          ),
        ),
        title: Text(movement.productName),
        subtitle: Text(
          [
            l10n.inventoryMovementType(movement.type),
            if (createdAt != null)
              DateFormat.yMMMd(
                Localizations.localeOf(context).toLanguageTag(),
              ).add_jm().format(createdAt),
          ].join(' • '),
        ),
        trailing: Semantics(
          label: l10n.inventoryDelta(delta),
          child: Text(
            delta,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: movement.delta > 0
                      ? Colors.green
                      : movement.delta < 0
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.primary,
                ),
          ),
        ),
      ),
    );
  }
}
