import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_news.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_news_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where a seller tells the shop's followers something (`/seller/news`).
class ShopNewsScreen extends ConsumerStatefulWidget {
  const ShopNewsScreen({super.key});

  @override
  ConsumerState<ShopNewsScreen> createState() => _ShopNewsScreenState();
}

class _ShopNewsScreenState extends ConsumerState<ShopNewsScreen> {
  final TextEditingController _text = .new();
  String? _productId;
  bool _tooShort = false;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _run(String done, Future<Object?> Function(MyShopNews) change) async {
    final context = this.context;
    setState(() => _busy = true);
    final error = await change(ref.read(myShopNewsProvider.notifier));
    if (!context.mounted) return;
    setState(() {
      _busy = false;
      if (error == null) {
        _text.clear();
        _productId = null;
      }
    });
    ref
        .read(appMessengerProvider)
        .show(context, error == null ? done : friendlyError(error, context.l10n));
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    final tooShort = text.length < ShopNews.minLength;
    setState(() => _tooShort = tooShort);
    if (tooShort) return;
    await _run(context.l10n.shopNewsSent, (news) => news.send(text, productId: _productId));
  }

  Future<void> _remove(ShopNews item) async {
    final context = this.context;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'remove-shop-news'),
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.shopNewsRemoveTitle),
        content: Text(l10n.shopNewsRemoveBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.remove)),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error = await ref.read(myShopNewsProvider.notifier).remove(item.id);
    if (!context.mounted) return;
    ref
        .read(appMessengerProvider)
        .show(context, error == null ? l10n.shopNewsRemoved : friendlyError(error, context.l10n));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final products =
        ref.watch(sellerProductsProvider.select((state) => state.value?.items)) ?? const [];
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.shopNewsTitle)),
      body: ref
          .watch(myShopNewsProvider)
          .when(
            loading: () => const AppSkeletonList(rows: 3),
            error: (error, _) => AppErrorState(
              message: friendlyError(error, l10n),
              onRetry: () => ref.invalidate(myShopNewsProvider),
            ),
            data: (news) => AppSectionedList(
              padding: const EdgeInsets.all(AppSpace.md),
              leading: [
                Text(l10n.shopNewsIntro),
                AppSpace.gapMd,
                TextField(
                  key: AppWidgetKeys.shopNewsText,
                  controller: _text,
                  maxLength: ShopNews.maxLength,
                  minLines: 2,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: l10n.shopNewsText,
                    errorText: _tooShort ? l10n.shopNewsInvalid : null,
                  ),
                ),
                AppSpace.gapSm,
                DropdownButtonFormField<String?>(
                  key: ValueKey(('shop-news-product', _productId)),
                  initialValue: _productId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.shopNewsProduct),
                  items: [
                    DropdownMenuItem(child: Text(l10n.shopNewsNoProduct)),
                    for (final product in products)
                      if (!product.hidden)
                        DropdownMenuItem(
                          value: product.id,
                          child: Text(product.name, overflow: .ellipsis),
                        ),
                  ],
                  onChanged: (id) => setState(() => _productId = id),
                ),
                AppSpace.gapMd,
                Text(l10n.shopNewsLeft(news.leftThisWeek)),
                AppSpace.gapSm,
                FilledButton.icon(
                  key: AppWidgetKeys.shopNewsSend,
                  onPressed: _busy || news.leftThisWeek == 0 ? null : _send,
                  icon: const Icon(Icons.campaign_outlined),
                  label: Text(l10n.shopNewsSend),
                ),
                AppSpace.gapMd,
              ],
              itemCount: news.items.length,
              itemBuilder: (context, index) {
                final item = news.items[index];
                return Card(
                  child: ListTile(
                    title: Text(item.text),
                    subtitle: Text(item.createdAt.mediumDateTime(l10n.localeName)),
                    trailing: IconButton(
                      tooltip: l10n.shopNewsRemoveTitle,
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: _busy ? null : () => unawaited(_remove(item)),
                    ),
                  ),
                );
              },
            ),
          ),
    );
  }
}
