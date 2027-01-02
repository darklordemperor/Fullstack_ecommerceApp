import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/wishlist_share_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Opens [WishlistSharePanel] from the bottom of the screen, above the tab bar:
/// inside the tab, the bar would cover its buttons.
Future<void> showWishlistShare(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  showDragHandle: true,
  useSafeArea: true,
  isScrollControlled: true,
  routeSettings: const RouteSettings(name: 'wishlist-share'),
  builder: (_) => const WishlistSharePanel(),
);

/// Makes the link of the customer's wishlist, sends it, and switches it off.
class WishlistSharePanel extends ConsumerWidget {
  const WishlistSharePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final share = ref.watch(wishlistShareProvider);
    final code = share.value;
    final busy = share.isLoading || ref.watch(marketplaceShareControllerProvider).isLoading;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: AppSpace.lg, right: AppSpace.lg, bottom: AppSpace.lg),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Text(l10n.wishlistShareTitle, style: Theme.of(context).textTheme.titleLarge),
          AppSpace.gapSm,
          Text(code == null ? l10n.wishlistShareExplain : l10n.wishlistShareOn),
          if (share.hasError && !share.isLoading) ...[
            AppSpace.gapSm,
            Text(
              friendlyError(share.error!, l10n),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          AppSpace.gapLg,
          FilledButton.icon(
            key: AppWidgetKeys.wishlistShareSend,
            onPressed: busy ? null : () => _send(context, ref),
            icon: const Icon(Icons.ios_share_rounded),
            label: Text(code == null ? l10n.wishlistShareStart : l10n.wishlistShareSend),
          ),
          if (code != null) ...[
            AppSpace.gapSm,
            OutlinedButton.icon(
              key: AppWidgetKeys.wishlistShareStop,
              onPressed: busy ? null : () => ref.read(wishlistShareProvider.notifier).stop(),
              icon: const Icon(Icons.link_off_rounded),
              label: Text(l10n.wishlistShareStop),
            ),
          ],
        ],
      ),
    );
  }

  /// Opens the share sheet of the phone, after making the link if needed.
  Future<void> _send(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final origin = shareOriginForContext(context);
    if (ref.read(wishlistShareProvider).value == null) {
      await ref.read(wishlistShareProvider.notifier).start();
      if (!context.mounted) return;
    }
    final code = ref.read(wishlistShareProvider).value;
    if (code == null) return;
    await ref
        .read(marketplaceShareControllerProvider.notifier)
        .shareWishlist(code: code, title: l10n.wishlistShareMessage, origin: origin);
  }
}
