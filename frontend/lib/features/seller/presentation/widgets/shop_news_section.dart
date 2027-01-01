import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/content_report_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/content_report_widgets.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_news_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What the shop last told its followers, on its page. Shows nothing while
/// there is none or it cannot be read.
class ShopNewsSection extends ConsumerWidget {
  const ShopNewsSection({super.key, required this.sellerKey});

  final String sellerKey;

  /// Only the latest: the page is about the shop's products.
  static const _shown = 3;

  static Future<void> _report(BuildContext context, WidgetRef ref, String id) async {
    final draft = await ContentReportDialog.show(context, .shopNews);
    if (draft == null || !context.mounted) return;
    await ref.read(contentReportMutationProvider.notifier).report(.shopNews, id, draft);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(contentReportMutationProvider, (previous, next) {
      final messenger = ref.read(appMessengerProvider);
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        messenger.show(context, contentReportError(context.l10n, next.error));
      }
      if (next.sentSerial != (previous?.sentSerial ?? 0)) {
        messenger.show(context, context.l10n.reportSent);
      }
    });
    final userId = ref.watch(authProvider.select((auth) => auth.user?.id));
    final news = ref.watch(shopNewsProvider(sellerKey).select((state) => state.value)) ?? const [];
    if (news.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(left: AppSpace.lg, top: AppSpace.lg, right: AppSpace.lg),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            l10n.shopNewsSection,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
          ),
          AppSpace.gapSm,
          for (final item in news.take(_shown))
            Card(
              child: ListTile(
                title: Text(item.text),
                subtitle: Text(item.createdAt.mediumDate(l10n.localeName)),
                onTap: switch (item.productId) {
                  final id? => () => unawaited(ProductDetailRoute(id: id).push<void>(context)),
                  null => null,
                },
                trailing: userId == null || userId == item.sellerId
                    ? null
                    : ContentReportButton(
                        onPressed: () => unawaited(_report(context, ref, item.id)),
                      ),
              ),
            ),
        ],
      ),
    );
  }
}
