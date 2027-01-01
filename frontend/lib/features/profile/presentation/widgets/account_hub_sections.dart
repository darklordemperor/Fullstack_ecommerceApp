import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_staff.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_staff_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Account tab entries that used to live in the home drawer: purchases,
/// refunds, support and, for approved sellers and shop staff, the shop.
class AccountShoppingSection extends ConsumerWidget {
  const AccountShoppingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final approvedSeller = ref.watch(
      authProvider.select((auth) => auth.user?.isApprovedSeller == true),
    );
    final work = ref.watch(myShopWorkProvider.select((state) => state.value)) ?? const ShopWork();
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        AccountSectionHeader(title: l10n.accountShoppingSection),
        ListTile(
          key: AppWidgetKeys.accountOrdersButton,
          leading: const Icon(Icons.receipt_long_outlined),
          title: Text(l10n.myOrders),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => const OrdersRoute().push<void>(context),
        ),
        ListTile(
          key: AppWidgetKeys.accountVouchersButton,
          leading: const Icon(Icons.confirmation_number_outlined),
          title: Text(l10n.voucherWalletTitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => const VoucherWalletRoute().push<void>(context),
        ),
        ListTile(
          key: AppWidgetKeys.accountPointsButton,
          leading: const Icon(Icons.stars_outlined),
          title: Text(l10n.pointsTitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => const PointsRoute().push<void>(context),
        ),
        ListTile(
          leading: const Icon(Icons.currency_exchange_rounded),
          title: Text(l10n.refundRequestsMenu),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => const RefundRequestsRoute().push<void>(context),
        ),
        ListTile(
          key: AppWidgetKeys.accountReturnsButton,
          leading: const Icon(Icons.assignment_return_outlined),
          title: Text(l10n.returnsTitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => const ReturnsRoute().push<void>(context),
        ),
        ListTile(
          key: AppWidgetKeys.accountChatsButton,
          leading: const Icon(Icons.chat_bubble_outline_rounded),
          title: Text(l10n.chatsTitle),
          trailing: UnreadChevron(
            count: ref.watch(chatUnreadProvider(.customer).select((state) => state.value)) ?? 0,
          ),
          onTap: () => const ChatsRoute().push<void>(context),
        ),
        ListTile(
          leading: const Icon(Icons.support_agent_rounded),
          title: Text(l10n.customerSupportMenu),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => const SupportRoute().push<void>(context),
        ),
        if (work.membership != null || work.invitations.isNotEmpty)
          ListTile(
            key: AppWidgetKeys.accountShopWorkButton,
            leading: const Icon(Icons.badge_outlined),
            title: Text(l10n.shopWorkTitle),
            trailing: UnreadChevron(count: work.invitations.length),
            onTap: () => const ShopWorkRoute().push<void>(context),
          ),
        if (approvedSeller || work.may(.customers))
          ListTile(
            key: AppWidgetKeys.accountShopChatsButton,
            leading: const Icon(Icons.forum_outlined),
            title: Text(l10n.shopChatsTitle),
            trailing: UnreadChevron(
              count: ref.watch(chatUnreadProvider(.seller).select((state) => state.value)) ?? 0,
            ),
            onTap: () => const ChatsRoute(seller: true).push<void>(context),
          ),
        if (approvedSeller || work.may(.orders))
          ListTile(
            key: AppWidgetKeys.accountShopReturnsButton,
            leading: const Icon(Icons.assignment_return_rounded),
            title: Text(l10n.shopReturnsTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => const ReturnsRoute(seller: true).push<void>(context),
          ),
        if (approvedSeller || work.membership != null)
          ListTile(
            key: AppWidgetKeys.accountSellerDashboardButton,
            leading: const Icon(Icons.storefront_rounded),
            title: Text(l10n.sellerDashboard),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => const SellerDashboardRoute().push<void>(context),
          ),
      ],
    );
  }
}

/// A chat row's trailing: the unread message count, when there is one, and
/// the chevron.
class UnreadChevron extends StatelessWidget {
  const UnreadChevron({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        if (count > 0) ...[Badge.count(count: count), const SizedBox(width: 8)],
        const Icon(Icons.chevron_right),
      ],
    );
  }
}

/// Theme and language switches, moved here from the home drawer.
class AccountPreferencesSection extends ConsumerWidget {
  const AccountPreferencesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dark = ref.watch(appSettingsProvider.select((s) => s.themeMode == .dark));
    final english = ref.watch(appSettingsProvider.select((s) => s.languageCode == 'en'));
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        AccountSectionHeader(title: l10n.preferences),
        ListTile(
          leading: Icon(dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
          title: Text(l10n.theme),
          subtitle: Text(dark ? l10n.dark : l10n.light),
          onTap: () => ref.read(appSettingsProvider.notifier).toggleTheme(),
        ),
        ListTile(
          leading: const Icon(Icons.language_rounded),
          title: Text(l10n.language),
          // Each language is named in itself, so either reader finds theirs.
          subtitle: Text(english ? l10n.languageEnglishNative : l10n.languageThaiNative),
          onTap: () => ref.read(appSettingsProvider.notifier).toggleLanguage(),
        ),
      ],
    );
  }
}

class AccountSectionHeader extends StatelessWidget {
  const AccountSectionHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.lg, AppSpace.lg, AppSpace.xs),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: .w900,
          ),
        ),
      ),
    );
  }
}
