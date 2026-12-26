import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_comparison_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Chooses a product for comparing and, once two are chosen, opens the
/// comparison. The comparison needs an account, like every page but products
/// and shops, so signed-out visitors do not see it.
class ProductCompareButton extends ConsumerWidget {
  const ProductCompareButton({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(authProvider.select((state) => state.isLoggedIn))) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final chosen = ref.watch(productComparisonProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: .center,
        children: [
          FilterChip(
            key: AppWidgetKeys.productCompareToggle,
            avatar: const Icon(Icons.compare_arrows_rounded),
            showCheckmark: false,
            label: Text(l10n.compareAdd),
            selected: chosen.contains(productId),
            onSelected: (_) {
              if (ref.read(productComparisonProvider.notifier).toggle(productId)) return;
              ref.read(appMessengerProvider).show(context, l10n.compareFull(maxComparedProducts));
            },
          ),
          if (chosen.length > 1 || (chosen.isNotEmpty && !chosen.contains(productId)))
            TextButton(
              key: AppWidgetKeys.productCompareOpen,
              onPressed: () => const CompareRoute().push<void>(context),
              child: Text(l10n.compareOpen(chosen.length)),
            ),
        ],
      ),
    );
  }
}
