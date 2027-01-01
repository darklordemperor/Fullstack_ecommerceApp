import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/network/http_status_codes.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/wishlist_share_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/widgets/wishlist_grid.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The products behind a wishlist link; it never says whose they are.
class SharedWishlistScreen extends ConsumerWidget {
  const SharedWishlistScreen({required this.code, super.key});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = sharedWishlistProvider(code);
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.sharedWishlistTitle)),
      body: ResponsiveCenter(
        child: ref
            .watch(provider)
            .when(
              loading: () => const AppSkeletonProductGrid(),
              error: (error, _) =>
                  error is DioException && error.response?.statusCode == HttpStatusCodes.notFound
                  ? AppEmptyState(
                      icon: Icons.link_off_rounded,
                      title: l10n.sharedWishlistGone,
                      message: l10n.sharedWishlistGoneBody,
                    )
                  : AppErrorState(
                      message: friendlyError(error, l10n),
                      onRetry: () => ref.invalidate(provider),
                    ),
              data: (items) => items.isEmpty
                  ? AppEmptyState(
                      icon: Icons.favorite_border_rounded,
                      title: l10n.sharedWishlistEmpty,
                      message: l10n.sharedWishlistEmptyBody,
                    )
                  : WishlistGrid(items: items),
            ),
      ),
    );
  }
}
