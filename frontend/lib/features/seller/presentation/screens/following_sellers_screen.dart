import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/scroll_insets.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_storefront_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Followed shops on their own page (`/following`). The wishlist tab shows
/// the same [FollowingSellersList] as its second tab.
class FollowingSellersScreen extends StatelessWidget {
  const FollowingSellersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.following)),
      body: const FollowingSellersList(),
    );
  }
}

class FollowingSellersList extends ConsumerWidget {
  const FollowingSellersList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final followed = ref.watch(followingSellersProvider);
    return ResponsiveCenter(
      child: followed.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => AppErrorState(
          message: friendlyError(error, l10n),
          onRetry: () => ref.invalidate(followingSellersProvider),
        ),
        data: (page) {
          if (page.items.isEmpty) {
            return AppEmptyState(
              icon: Icons.storefront_outlined,
              title: l10n.followingEmptyTitle,
              message: l10n.followingEmptyMessage,
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(followingSellersProvider.future),
            child: ListView.separated(
              padding: context.clearBottomInset(const .all(AppSpace.lg)),
              itemCount: page.items.length,
              separatorBuilder: (_, _) => AppSpace.gapMd,
              itemBuilder: (context, index) {
                final item = page.items[index];
                final profile = item.profile;
                final sellerKey = profile.slug.isEmpty ? profile.sellerId : profile.slug;
                final followers = l10n.followingFollowerCount(profile.followerCount);
                return Card(
                  child: ListTile(
                    onTap: () => SellerProfileRoute(seller: sellerKey).push<void>(context),
                    leading: CircleAvatar(
                      child: profile.logoUrl == null
                          ? Text(
                              profile.shopName.isEmpty
                                  ? context.l10n.shopInitialFallback
                                  : profile.shopName.characters.first,
                            )
                          : ClipOval(
                              child: AppProductImage(
                                image: profile.logoUrl!,
                                width: 40,
                                height: 40,
                                semanticLabel: l10n.shopLogoLabel(profile.shopName),
                              ),
                            ),
                    ),
                    title: Row(
                      children: [
                        Flexible(child: Text(profile.shopName)),
                        if (profile.verified) ...[
                          AppSpace.gapXs,
                          Icon(
                            Icons.verified_rounded,
                            size: AppIconSize.sm,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      profile.location.isEmpty ? followers : '$followers • ${profile.location}',
                    ),
                    trailing: Semantics(
                      label: item.notificationsEnabled
                          ? l10n.followingAlertsOn(profile.shopName)
                          : l10n.followingAlertsOff(profile.shopName),
                      child: Switch(
                        value: item.notificationsEnabled,
                        onChanged: (enabled) => ref
                            .read(followingSellersProvider.notifier)
                            .setNotifications(sellerKey, enabled: enabled),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
