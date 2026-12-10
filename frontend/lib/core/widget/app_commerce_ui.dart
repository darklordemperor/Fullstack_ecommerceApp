import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Hero tags shared by a product card and the product page it opens.
abstract final class AppHeroTags {
  static String productImage(String productId) => 'product-image-$productId';
}

/// One product line of a checkout or an order: thumbnail, name, a meta line
/// (shop, option, SKU), then the unit price and quantity on one row.
class AppLineItemTile extends StatelessWidget {
  const AppLineItemTile({
    super.key,
    required this.image,
    required this.name,
    required this.meta,
    required this.price,
    required this.quantity,
  });

  final String image;
  final String name;
  final String meta;

  /// The formatted unit price.
  final String price;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: AppRadius.brSm,
            child: AppProductImage(image: image, width: 64, height: 64),
          ),
          AppSpace.gapMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (meta.isNotEmpty)
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                AppSpace.gapXs,
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        price,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text(
                      l10n.lineQuantity(quantity),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: muted,
                        fontWeight: FontWeight.w700,
                      ),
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

/// An order status pill styled the same in every list: awaiting payment on
/// the brand gradient, active and finished orders on the accent gradient,
/// and closed ones (cancelled, refunded, expired) as a quiet outline.
class AppOrderStatusBadge extends StatelessWidget {
  const AppOrderStatusBadge({super.key, required this.status});

  /// The API status value, such as `pending_payment` or `shipped`.
  final String status;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.orderStatusName(status);
    final closed = switch (status) {
      'cancelled' || 'refunded' || 'expired' => true,
      _ => false,
    };
    if (!closed) {
      return AppGradientPill(label: label, accent: status != 'pending_payment');
    }
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.brPill,
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.xs),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// A count bubble on the corner of [child] (a cart or bell button). A new
/// count pops in with a short scale animation; 0 hides the bubble.
class AppCountBadge extends StatelessWidget {
  const AppCountBadge({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        PositionedDirectional(
          end: AppSpace.xs,
          top: AppSpace.xs,
          child: IgnorePointer(
            child: AnimatedSwitcher(
              duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 120),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
                child: child,
              ),
              child: count <= 0
                  ? const SizedBox.shrink()
                  : CircleAvatar(
                      key: ValueKey<int>(count),
                      radius: 10,
                      backgroundColor: context.visuals.onBrand,
                      child: Text(
                        count > 99 ? '99+' : '$count',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The total of a checkout or an order: the label, then the amount in large
/// gradient type at the end. At large text sizes the amount wraps below.
class AppTotalRow extends StatelessWidget {
  const AppTotalRow({super.key, required this.label, required this.amount});

  final String label;

  /// The formatted amount.
  final String amount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.md,
        children: [
          Text(label, style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          AppGradientText(
            amount,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}
