import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Lets a shop tick its own products, up to [limit]. Products keep the order
/// they were chosen in.
class ShopProductPicker extends ConsumerStatefulWidget {
  const ShopProductPicker({required this.chosen, required this.limit, super.key});

  final List<String> chosen;
  final int limit;

  /// The ids chosen; [chosen] itself when the sheet was closed.
  static Future<List<String>> show(
    BuildContext context, {
    required List<String> chosen,
    required int limit,
  }) async {
    final ids = await showModalBottomSheet<List<String>>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      routeSettings: const RouteSettings(name: 'choose-shop-products'),
      builder: (_) => ShopProductPicker(chosen: chosen, limit: limit),
    );
    return ids ?? chosen;
  }

  @override
  ConsumerState<ShopProductPicker> createState() => _ShopProductPickerState();
}

class _ShopProductPickerState extends ConsumerState<ShopProductPicker> {
  late final List<String> _chosen = [...widget.chosen];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final products = ref.watch(sellerProductsProvider);
    final page = products.value;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
          child: Text(l10n.shopSectionChosen(_chosen.length, widget.limit)),
        ),
        Expanded(
          child: page == null
              ? Center(
                  child: products.hasError
                      ? AppErrorState(
                          message: friendlyError(products.error!, l10n),
                          onRetry: () => ref.invalidate(sellerProductsProvider),
                        )
                      : const CircularProgressIndicator(),
                )
              : ListView.builder(
                  itemCount: page.items.length + 1,
                  itemBuilder: (context, index) {
                    if (index == page.items.length) {
                      return AppLoadMoreFooter(
                        hasMore: page.hasMore,
                        loading: page.loadingMore,
                        failed: page.loadMoreFailed,
                        onLoadMore: () =>
                            unawaited(ref.read(sellerProductsProvider.notifier).loadMore()),
                      );
                    }
                    final product = page.items[index];
                    final ticked = _chosen.contains(product.id);
                    return CheckboxListTile(
                      key: AppWidgetKeys.shopSectionProduct(product.id),
                      value: ticked,
                      title: Text(product.name),
                      subtitle: product.hidden ? Text(l10n.shopSectionHidden) : null,
                      onChanged: ticked || _chosen.length < widget.limit
                          ? (_) => setState(
                              () => ticked ? _chosen.remove(product.id) : _chosen.add(product.id),
                            )
                          : null,
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: FilledButton(
            key: AppWidgetKeys.shopSectionProductsSave,
            onPressed: () => Navigator.pop(context, _chosen),
            child: Text(l10n.shopSectionSave),
          ),
        ),
      ],
    );
  }
}
