import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:material_ui/material_ui.dart';

class ProductMetaChip extends StatelessWidget {
  const ProductMetaChip({
    super.key,
    required this.icon,
    required this.label,
    this.highlighted = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = highlighted ? colors.primary : colors.onSurfaceVariant;
    final chip = Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: highlighted ? colors.primary.withValues(alpha: .1) : colors.surfaceContainerHighest,
        borderRadius: AppRadius.brPill,
        border: Border.fromBorderSide(BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: .ellipsis,
              style: TextStyle(color: foreground, fontWeight: .w800, fontSize: 12),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return chip;
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(onTap: onTap, borderRadius: .circular(999), child: chip),
      ),
    );
  }
}

class ProductQuantityStepper extends StatelessWidget {
  const ProductQuantityStepper({
    super.key,
    required this.value,
    required this.canDecrease,
    required this.canIncrease,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int value;
  final bool canDecrease;
  final bool canIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: .min,
      children: [
        IconButton.filledTonal(
          tooltip: l10n.decreaseQuantity,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: canDecrease ? onDecrease : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        SizedBox(
          width: 52,
          child: Text(
            '$value',
            textAlign: .center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900),
          ),
        ),
        IconButton.filledTonal(
          tooltip: l10n.increaseQuantity,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: canIncrease ? onIncrease : null,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}
