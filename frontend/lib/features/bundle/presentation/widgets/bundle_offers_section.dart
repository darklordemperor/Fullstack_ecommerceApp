import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/bundle/domain/entities/bundle_models.dart';
import 'package:ecommerce_frontend/features/bundle/presentation/providers/bundle_provider.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The bundles a product belongs to, on its page. Hidden without any.
class BundleOffersSection extends ConsumerWidget {
  const BundleOffersSection({required this.productId, super.key});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offers = ref.watch(productBundlesProvider(productId).select((state) => state.value));
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        for (final offer in offers ?? const <BundleOfferModel>[])
          BundleOfferCard(offer: offer, productId: productId),
      ],
    );
  }
}

/// One bundle: what is in it, what it costs, and a button for all of it.
class BundleOfferCard extends ConsumerStatefulWidget {
  const BundleOfferCard({required this.offer, required this.productId, super.key});

  final BundleOfferModel offer;

  /// The product whose page this is on.
  final String productId;

  @override
  ConsumerState<BundleOfferCard> createState() => _BundleOfferCardState();
}

class _BundleOfferCardState extends ConsumerState<BundleOfferCard> {
  bool _busy = false;

  Future<void> _addAll() async {
    final context = this.context;
    final messenger = ref.read(appMessengerProvider).of(context);
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      for (final product in widget.offer.products) {
        await ref.read(cartProvider.notifier).add(product.id, 1);
      }
      messenger.show(l10n.addedToCart);
    } catch (error) {
      messenger.show(friendlyError(error, l10n));
    }
    if (!context.mounted) return;
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = ref.watch(moneyLocaleProvider);
    final offer = widget.offer;
    final signedIn = ref.watch(authProvider.select((auth) => auth.user != null));
    final price = (offer.priceSatang / 100).asCurrency(locale);
    return Card(
      key: AppWidgetKeys.bundleOffer(offer.id),
      margin: const EdgeInsets.only(bottom: AppSpace.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Text(
              l10n.bundleOfferTitle(offer.name, offer.discountPercent),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: .w900),
            ),
            for (final product in offer.products)
              ListTile(
                contentPadding: .zero,
                title: Text(product.name),
                trailing: Text(product.price.asCurrency(locale)),
                onTap: product.id == widget.productId
                    ? null
                    : () => ProductDetailRoute(id: product.id).push<void>(context),
              ),
            Wrap(
              spacing: AppSpace.sm,
              crossAxisAlignment: .center,
              children: [
                Text(
                  offer.hasOptions ? l10n.bundleFromPrice(price) : price,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: .w900,
                  ),
                ),
                Text(
                  (offer.regularSatang / 100).asCurrency(locale),
                  style: const TextStyle(decoration: .lineThrough),
                ),
              ],
            ),
            AppSpace.gapXs,
            Text(offer.hasOptions ? l10n.bundleChooseOptions : l10n.bundleAtCheckout),
            if (signedIn && !offer.hasOptions) ...[
              AppSpace.gapSm,
              FilledButton.tonalIcon(
                key: AppWidgetKeys.bundleAddAll(offer.id),
                onPressed: _busy ? null : () => unawaited(_addAll()),
                icon: const Icon(Icons.add_shopping_cart_rounded),
                label: Text(l10n.bundleAddAll),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
