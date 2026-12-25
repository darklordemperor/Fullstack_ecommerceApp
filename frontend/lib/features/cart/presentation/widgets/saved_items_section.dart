import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What the customer set aside for later, under the cart.
class SavedItemsSection extends StatelessWidget {
  const SavedItemsSection({
    super.key,
    required this.items,
    required this.onMoveToCart,
    required this.onRemove,
  });

  final List<SavedCartItem> items;
  final ValueChanged<SavedCartItem> onMoveToCart;
  final ValueChanged<SavedCartItem> onRemove;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Semantics(
              header: true,
              child: Text(
                context.l10n.savedForLater(items.length),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900),
              ),
            ),
          ),
          for (final item in items)
            SavedItemTile(
              key: AppWidgetKeys.savedCartLine(item.lineId),
              item: item,
              onMoveToCart: () => onMoveToCart(item),
              onRemove: () => onRemove(item),
            ),
        ],
      ),
    );
  }
}

class SavedItemTile extends ConsumerWidget {
  const SavedItemTile({
    super.key,
    required this.item,
    required this.onMoveToCart,
    required this.onRemove,
  });

  final SavedCartItem item;
  final VoidCallback onMoveToCart;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final moneyLocale = ref.watch(moneyLocaleProvider);
    final line = item.line;
    final soldOut = item.stock <= 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.all(.circular(10)),
            child: AppProductImage(image: line.image, width: 64, height: 64),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                InkWell(
                  onTap: () => ProductDetailRoute(id: line.productId).push<void>(context),
                  child: Text(
                    line.name,
                    maxLines: 2,
                    overflow: .ellipsis,
                    style: const TextStyle(fontWeight: .w800),
                  ),
                ),
                if (line.variantName.isNotEmpty)
                  Text(line.variantName, style: TextStyle(color: colors.onSurfaceVariant)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    Text(
                      line.price.asCurrency(moneyLocale),
                      style: TextStyle(color: colors.primary, fontWeight: .w900),
                    ),
                    if (soldOut)
                      Text(
                        l10n.outOfStock,
                        style: TextStyle(color: colors.error, fontWeight: .w800),
                      )
                    else
                      Text(
                        l10n.savedQuantity(line.quantity),
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                  ],
                ),
                Wrap(
                  crossAxisAlignment: .center,
                  children: [
                    TextButton(
                      key: AppWidgetKeys.moveToCart(item.lineId),
                      onPressed: soldOut ? null : onMoveToCart,
                      child: Text(l10n.moveToCart),
                    ),
                    IconButton(
                      tooltip: l10n.removeSaved(line.name),
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: onRemove,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
