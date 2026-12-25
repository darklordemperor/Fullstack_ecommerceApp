import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Takes a product off the shop without deleting it, or puts it back.
class HideProductButton extends ConsumerWidget {
  const HideProductButton({
    super.key,
    required this.productId,
    required this.productName,
    required this.hidden,
  });

  final String productId;
  final String productName;
  final bool hidden;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final idle = ref.watch(
      sellerProductMutationProvider.select((state) => state.operation == null),
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: AppWidgetKeys.hideProductButton(productId),
        style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
        icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18),
        label: Text(hidden ? context.l10n.showProduct : context.l10n.hideProduct),
        onPressed: idle ? () => _toggle(context, ref) : null,
      ),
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

/// Marks a hidden product in the seller's list.
class ProductHiddenLabel extends StatelessWidget {
  const ProductHiddenLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: .min,
      children: [
        Icon(Icons.visibility_off_outlined, size: 16, color: theme.colorScheme.onSurfaceVariant),
        AppSpace.gapXs,
        Flexible(
          child: Text(
            context.l10n.productHiddenLabel,
            style: theme.textTheme.bodySmall?.copyWith(fontWeight: .w700),
          ),
        ),
      ],
    );
  }
}
