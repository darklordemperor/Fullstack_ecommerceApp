import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Recipient, phone, location, default badge and a needs-review warning for
/// one address. Text wraps rather than truncating so long Thai addresses stay
/// readable at large font scales.
class AddressSummary extends ConsumerWidget {
  const AddressSummary({
    super.key,
    required this.addressId,
    this.showDefaultBadge = true,
    this.onComplete,
  });

  final String addressId;
  final bool showDefaultBadge;

  /// Shown as a "Complete" action next to the needs-review warning.
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final address = ref.watch(addressByIdProvider(addressId));
    if (address == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              address.recipientName,
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (address.phone.isNotEmpty) Text(address.phone, style: theme.textTheme.bodyMedium),
            if (showDefaultBadge && address.isDefault)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: theme.colorScheme.primary),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  child: Text(
                    l10n.addressDefaultBadge,
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.primary),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(address.formatted, style: theme.textTheme.bodyMedium),
        if (address.needsReview) ...[
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 18, color: theme.colorScheme.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.addressNeedsReview,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                ),
              ),
            ],
          ),
          // On its own line: beside the warning it overflowed narrow cards
          // (checkout's "Deliver to") at large text.
          if (onComplete != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: onComplete, child: Text(l10n.addressComplete)),
            ),
        ],
      ],
    );
  }
}
