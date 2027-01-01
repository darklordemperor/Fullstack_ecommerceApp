import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/delivery_window_line.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_question_widgets.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ProductSellerCard extends ConsumerWidget {
  const ProductSellerCard({super.key, required this.productId, required this.sellerKey});

  final String productId;
  final String sellerKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = productSellerSummaryProvider(sellerKey);
    final summary = ref.watch(provider);
    final data = summary.value;
    final loggedIn = ref.watch(authProvider.select((state) => state.isLoggedIn));
    final currentUserId = ref.watch(authProvider.select((state) => state.user?.id));

    ref.listen(provider.select((value) => value.value?.actionErrorSerial ?? 0), (previous, next) {
      if (next <= (previous ?? 0)) return;
      final error = ref.read(provider).value?.actionError;
      if (error == null) return;
      ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
    });

    if (summary.hasError && data == null) {
      return AppInfoPanel(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(context.l10n.sellerInfoUnavailable, style: const TextStyle(fontWeight: .w900)),
            const SizedBox(height: 8),
            Text(context.l10n.sellerSummaryError),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(provider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(context.l10n.retry),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _viewShop(context),
                  icon: const Icon(Icons.storefront_outlined),
                  label: Text(context.l10n.viewShop),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (data == null) {
      return AppInfoPanel(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 14),
            Expanded(child: Text(context.l10n.sellerProfileLoading)),
          ],
        ),
      );
    }

    final profile = data.profile;
    final following = data.followStatus?.following == true;
    final colors = Theme.of(context).colorScheme;
    return AppInfoPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            crossAxisAlignment: .start,
            children: [
              Container(
                width: 60,
                height: 60,
                clipBehavior: .antiAlias,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: const BorderRadius.all(.circular(18)),
                ),
                child: profile.logoUrl == null
                    ? Center(
                        child: Text(
                          profile.shopName.characters.firstOrNull?.toUpperCase() ??
                              context.l10n.shopInitialFallback,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: colors.onPrimaryContainer, fontWeight: .w900),
                        ),
                      )
                    : AppProductImage(
                        image: profile.logoUrl!,
                        detail: .thumbnail,
                        semanticLabel: context.l10n.shopLogoLabel(profile.shopName),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            profile.shopName,
                            maxLines: 2,
                            overflow: .ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: .w900),
                          ),
                        ),
                        if (profile.verified) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.verified_rounded, color: colors.primary, size: 20),
                        ],
                      ],
                    ),
                    if (profile.location.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        profile.location,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      context.l10n.shopFollowersProducts(
                        profile.followerCount.asCompact(ref.watch(moneyLocaleProvider)),
                        profile.productCount.asCompact(ref.watch(moneyLocaleProvider)),
                      ),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant, fontWeight: .w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (profile.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(profile.description, maxLines: 2, overflow: .ellipsis),
          ],
          if (profile.deliveryWindow case final window?) ...[
            const SizedBox(height: 12),
            DeliveryWindowLine(window: window),
          ],
          if (data.followStatus?.rewardCouponCode.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            Text(
              context.l10n.followerRewardCode(data.followStatus!.rewardCouponCode),
              style: TextStyle(color: colors.primary, fontWeight: .w900),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _viewShop(context),
                  icon: const Icon(Icons.storefront_outlined),
                  label: Text(context.l10n.viewShop),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: data.followInProgress ? null : () => _follow(context, ref, loggedIn),
                  icon: data.followInProgress
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(following ? Icons.check_rounded : Icons.add_rounded),
                  label: Text(following ? context.l10n.followingShop : context.l10n.followShop),
                ),
              ),
            ],
          ),
          if (profile.sellerId != currentUserId) ...[
            const SizedBox(height: 10),
            ProductChatButton(
              productId: productId,
              sellerId: profile.sellerId,
              shopName: profile.shopName,
            ),
          ],
        ],
      ),
    );
  }

  void _viewShop(BuildContext context) {
    unawaited(SellerProfileRoute(seller: sellerKey).push<void>(context));
  }

  void _follow(BuildContext context, WidgetRef ref, bool loggedIn) {
    if (!loggedIn) {
      final next = ProductDetailRoute(id: productId).location;
      LoginRoute(next: next).go(context);
      return;
    }
    unawaited(ref.read(productSellerSummaryProvider(sellerKey).notifier).toggleFollow());
  }
}

/// "Chat with shop": asks for the first message, writes it with this
/// product attached and opens the conversation. Signed-out shoppers go to
/// sign-in first.
class ProductChatButton extends ConsumerWidget {
  const ProductChatButton({
    super.key,
    required this.productId,
    required this.sellerId,
    required this.shopName,
  });

  final String productId;
  final String sellerId;
  final String shopName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final starting = ref.watch(chatStartProvider.select((state) => state.running));
    return SizedBox(
      width: .infinity,
      child: TextButton.icon(
        key: AppWidgetKeys.productChatWithShopButton,
        onPressed: starting ? null : () => unawaited(_start(context, ref)),
        icon: const Icon(Icons.chat_bubble_outline_rounded),
        label: Text(context.l10n.chatWithShop),
      ),
    );
  }

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    if (!ref.read(authProvider).isLoggedIn) {
      LoginRoute(next: ProductDetailRoute(id: productId).location).go(context);
      return;
    }
    final l10n = context.l10n;
    final body = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'start-shop-chat'),
      builder: (_) => ProductTextEntryDialog(
        title: l10n.chatMessageShop(shopName),
        label: l10n.chatMessageLabel,
        hint: l10n.chatMessageHint,
        minLength: 1,
        maxLength: 1000,
      ),
    );
    if (body == null || !context.mounted) return;
    final conversation = await ref
        .read(chatStartProvider.notifier)
        .start(sellerId: sellerId, body: body, productId: productId);
    if (!context.mounted) return;
    if (conversation == null) {
      final error = ref.read(chatStartProvider).error;
      if (error != null) ref.read(appMessengerProvider).show(context, friendlyError(error, l10n));
      return;
    }
    unawaited(ChatRoute(id: conversation.id, title: shopName).push<void>(context));
  }
}
