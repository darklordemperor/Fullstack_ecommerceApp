import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/product_start_field.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Takes a product off the shop without deleting it, or puts it back: now, or
/// at a time the seller plans.
class HideProductButton extends ConsumerWidget {
  const HideProductButton({
    super.key,
    required this.productId,
    required this.productName,
    required this.hidden,
    this.publishAt,
  });

  final String productId;
  final String productName;
  final bool hidden;

  /// When the hidden product goes on sale by itself.
  final DateTime? publishAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final idle = ref.watch(
      sellerProductMutationProvider.select((state) => state.operation == null),
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        spacing: AppSpace.md,
        children: [
          TextButton.icon(
            key: AppWidgetKeys.hideProductButton(productId),
            style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
            icon: Icon(
              hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
              size: 18,
            ),
            label: Text(hidden ? context.l10n.showProduct : context.l10n.hideProduct),
            onPressed: idle ? () => _toggle(context, ref) : null,
          ),
          if (hidden)
            TextButton.icon(
              key: AppWidgetKeys.scheduleProductButton(productId),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
              ),
              icon: const Icon(Icons.schedule_outlined, size: 18),
              label: Text(
                publishAt == null ? context.l10n.productPlanStart : context.l10n.productChangeStart,
              ),
              onPressed: idle ? () => _schedule(context, ref) : null,
            ),
        ],
      ),
    );
  }

  Future<void> _schedule(BuildContext context, WidgetRef ref) async {
    final messenger = ref.read(appMessengerProvider);
    final start = await pickProductStart(context, ref, initial: publishAt);
    if (start == null || !context.mounted) return;
    final saved = await ref.read(sellerProductMutationProvider.notifier).schedule(productId, start);
    if (!saved || !context.mounted) return;
    final language = Localizations.localeOf(context).toLanguageTag();
    messenger.show(
      context,
      context.l10n.productPlannedDone(productName, start.shortDateTime24(language)),
    );
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final messenger = ref.read(appMessengerProvider);
    final saved = await ref
        .read(sellerProductMutationProvider.notifier)
        .setHidden(productId, hidden: !hidden);
    if (!saved || !context.mounted) return;
    messenger.show(
      context,
      hidden
          ? context.l10n.productShownDone(productName)
          : context.l10n.productHiddenDone(productName),
    );
  }
}

/// Marks a hidden product in the seller's list, and says when it goes on sale.
class ProductHiddenLabel extends StatelessWidget {
  const ProductHiddenLabel({super.key, this.publishAt});

  final DateTime? publishAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: .min,
      children: [
        Icon(
          publishAt == null ? Icons.visibility_off_outlined : Icons.schedule_outlined,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        AppSpace.gapXs,
        Flexible(
          child: Text(switch (publishAt) {
            final start? => context.l10n.productPlannedLabel(
              start.shortDateTime24(Localizations.localeOf(context).toLanguageTag()),
            ),
            null => context.l10n.productHiddenLabel,
          }, style: theme.textTheme.bodySmall?.copyWith(fontWeight: .w700)),
        ),
      ],
    );
  }
}
