import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Starts a new product from this one and opens it for changes.
class CopyProductButton extends ConsumerWidget {
  const CopyProductButton({super.key, required this.productId, required this.productName});

  final String productId;
  final String productName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final idle = ref.watch(
      sellerProductMutationProvider.select((state) => state.operation == null),
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: AppWidgetKeys.copyProductButton(productId),
        style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
        icon: const Icon(Icons.copy_outlined, size: 18),
        label: Text(context.l10n.copyProduct),
        onPressed: idle ? () => _copy(context, ref) : null,
      ),
    );
  }

  Future<void> _copy(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ref.read(appMessengerProvider);
    final copyId = await ref
        .read(sellerProductMutationProvider.notifier)
        .copy(productId, name: l10n.copyProductName(productName));
    if (!context.mounted) return;
    if (copyId == null) {
      final error = ref.read(sellerProductMutationProvider).error;
      if (error != null) messenger.show(context, friendlyError(error, l10n));
      return;
    }
    messenger.show(context, l10n.copyProductDone);
    await SellerProductFormRoute(id: copyId).push<void>(context);
  }
}
