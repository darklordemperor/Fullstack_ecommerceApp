import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/scroll_insets.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/content_report_widgets.dart';
import 'package:ecommerce_frontend/features/push/presentation/widgets/push_preferences_card.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The inbox. The list is kept for the session (the home bell counts from
/// it), so opening the screen reloads it: notifications the server wrote
/// meanwhile, such as back-in-stock alerts, show without pulling to refresh.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _showPushSettings = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final notifications = ref.watch(notificationsProvider);
    final submitting = ref.watch(
      growthMutationProvider.select((state) => state.isRunning(.notification)),
    );
    _listenForMutationErrors(context, ref);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notifications, overflow: .ellipsis),
        actions: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: TextButton(
              onPressed: submitting || (notifications.value?.unreadCount ?? 0) == 0
                  ? null
                  : () => ref.read(growthMutationProvider.notifier).markAllNotificationsRead(),
              child: Text(l10n.readAll, maxLines: 1, overflow: .ellipsis),
            ),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(notificationsProvider.future),
          child: notifications.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => ListView(
              padding: context.clearBottomInset(const .all(16)),
              children: [
                PushSettingsToggleHeader(
                  expanded: _showPushSettings,
                  onToggle: () => setState(() => _showPushSettings = !_showPushSettings),
                ),
                const SizedBox(height: 16),
                AppErrorState(
                  message: friendlyError(error, l10n),
                  onRetry: () => ref.invalidate(notificationsProvider),
                ),
              ],
            ),
            data: (page) {
              if (page.items.isEmpty) {
                return ListView(
                  padding: context.clearBottomInset(const .all(16)),
                  children: [
                    PushSettingsToggleHeader(
                      expanded: _showPushSettings,
                      onToggle: () => setState(() => _showPushSettings = !_showPushSettings),
                    ),
                    SizedBox(height: MediaQuery.sizeOf(context).height * .12),
                    AppEmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: l10n.noNotifications,
                      message: l10n.paymentAndShippingUpdatesWillAppear,
                    ),
                  ],
                );
              }
              return ListView.separated(
                padding: context.clearBottomInset(const .all(16)),
                itemCount: page.items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  if (index == 0) {
                    return PushSettingsToggleHeader(
                      expanded: _showPushSettings,
                      onToggle: () => setState(() => _showPushSettings = !_showPushSettings),
                    );
                  }
                  final item = page.items[index - 1];
                  final (title, body) = notificationText(context.l10n, item);
                  return NotificationTile(
                    title: title,
                    body: body,
                    type: item.type,
                    unread: item.isUnread,
                    disabled: submitting,
                    onTap: () {
                      if (item.isUnread) {
                        unawaited(
                          ref.read(growthMutationProvider.notifier).markNotificationRead(item.id),
                        );
                      }
                      _open(context, item);
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

@visibleForTesting
class PushSettingsToggleHeader extends StatelessWidget {
  const PushSettingsToggleHeader({super.key, required this.expanded, required this.onToggle});

  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        OutlinedButton(
          key: AppWidgetKeys.notificationsPushSettingsButton,
          onPressed: onToggle,
          child: Row(
            children: [
              Icon(expanded ? Icons.expand_less_rounded : Icons.tune_rounded),
              const SizedBox(width: 8),
              Expanded(child: Text(l10n.pushSettingsTitle)),
            ],
          ),
        ),
        if (expanded) ...[const SizedBox(height: 12), const PushPreferencesCard()],
      ],
    );
  }
}

/// Opens what a tapped notification is about, if the app has a page for it.
void _open(BuildContext context, AppNotificationModel item) {
  switch (item) {
    case AppNotificationModel(productIdToOpen: final productId?):
      unawaited(ProductDetailRoute(id: productId).push<void>(context));
    case AppNotificationModel(lowStockProductId: final productId?):
      unawaited(SellerProductFormRoute(id: productId).push<void>(context));
    case AppNotificationModel(conversationIdToOpen: final conversationId?):
      unawaited(
        ChatRoute(
          id: conversationId,
          title: item.data['from'] ?? '',
          seller: item.data['side'] == 'seller',
        ).push<void>(context),
      );
    case AppNotificationModel(type: 'shop_news', data: {'seller_id': final String shop}):
      unawaited(SellerProfileRoute(seller: shop).push<void>(context));
    case AppNotificationModel(type: 'cart_reminder'):
      const CartRoute().go(context);
    case AppNotificationModel(type: 'points_expiring'):
      unawaited(const PointsRoute().push<void>(context));
    case AppNotificationModel(type: 'vouchers_expiring'):
      unawaited(const VoucherWalletRoute().push<void>(context));
    case AppNotificationModel(type: 'new_sign_in'):
      unawaited(const SignedInDevicesRoute().push<void>(context));
    case AppNotificationModel(type: 'email_changed'):
      unawaited(const ChangePasswordRoute().push<void>(context));
    case AppNotificationModel(type: 'staff_invitation'):
      unawaited(const ShopWorkRoute().push<void>(context));
    case AppNotificationModel(
      type: 'order_late' || 'order_cancelled',
      data: {'order_id': final String order},
    ):
      unawaited(OrderDetailRoute(id: order).push<void>(context));
    case AppNotificationModel(type: 'address_changed' || 'order_received' || 'ship_due'):
      unawaited(const SellerDashboardRoute().push<void>(context));
    case AppNotificationModel(opensShopReturns: final seller?):
      unawaited(ReturnsRoute(seller: seller).push<void>(context));
    default:
  }
}

/// The title and body to show: the app words content removals in the
/// user's language; other notifications keep the server's text.
(String, String) notificationText(AppLocalizations l10n, AppNotificationModel item) {
  if (item.type == 'chat_message' && (item.data['from'] ?? '').isNotEmpty) {
    return (
      l10n.chatNotificationTitle(item.data['from']!),
      item.data['photo'] == 'true' ? l10n.chatPhotoSent : item.body,
    );
  }
  if ((item.type, item.data) case (
    'low_stock',
    {'product_name': final String product, 'left': final String left},
  )) {
    return (l10n.lowStockNoticeTitle, l10n.lowStockNoticeBody(product, left));
  }
  if ((item.type, item.data) case ('review_reminder', {'product_name': final String product})) {
    final more = int.tryParse(item.data['more'] ?? '') ?? 0;
    return (
      l10n.reviewReminderNoticeTitle,
      more > 0
          ? l10n.reviewReminderNoticeBodyMore(product, more)
          : l10n.reviewReminderNoticeBody(product),
    );
  }
  if ((item.type, item.data) case ('cart_reminder', {'product_name': final String product})) {
    final more = int.tryParse(item.data['more'] ?? '') ?? 0;
    return (
      l10n.cartReminderNoticeTitle,
      more > 0
          ? l10n.cartReminderNoticeBodyMore(product, more)
          : l10n.cartReminderNoticeBody(product),
    );
  }
  if ((item.type, item.data) case (
    'points_expiring',
    {'points': final String points, 'day': final String day},
  )) {
    return (l10n.pointsExpiringNoticeTitle, l10n.pointsExpiringNoticeBody(points, _day(l10n, day)));
  }
  if ((item.type, item.data) case (
    'vouchers_expiring',
    {'code': final String code, 'shop': final String shop, 'day': final String day},
  )) {
    final more = int.tryParse(item.data['more'] ?? '') ?? 0;
    return (
      l10n.vouchersExpiringNoticeTitle,
      more > 0
          ? l10n.vouchersExpiringNoticeBodyMore(code, shop, _day(l10n, day), more)
          : l10n.vouchersExpiringNoticeBody(code, shop, _day(l10n, day)),
    );
  }
  if ((item.type, item.data) case ('shop_news', {'shop': final String shop})) {
    return (l10n.shopNewsNoticeTitle(shop), item.body);
  }
  if (item.type == 'new_sign_in') {
    final device = item.data['device'] ?? '';
    return (
      l10n.newSignInTitle,
      device.isEmpty ? l10n.newSignInBodyUnknown : l10n.newSignInBody(device),
    );
  }
  if ((item.type, item.data) case ('email_changed', {'email': final String email})) {
    return (l10n.emailChangedNoticeTitle, l10n.emailChangedNoticeBody(email));
  }
  if ((item.type, item.data) case ('staff_invitation', {'shop': final String shop})) {
    return (l10n.shopWorkTitle, l10n.shopWorkInvitation(shop));
  }
  if ((item.type, item.data) case ('address_changed', {'order_number': final String order})) {
    return (l10n.addressChangedNoticeTitle, l10n.addressChangedNoticeBody(order));
  }
  if ((item.type, item.data) case ('ship_due', {'orders': final String orders})) {
    return (l10n.shipDueNoticeTitle, l10n.shipDueNoticeBody(int.tryParse(orders) ?? 1));
  }
  if ((item.type, item.data) case (
    'order_late',
    {'order_number': final String order, 'shop': final String shop},
  )) {
    return (l10n.orderLateNoticeTitle, l10n.orderLateNoticeBody(shop, order));
  }
  if ((item.type, item.data) case (
    'order_cancelled',
    {'split_from_number': final String order, 'shop': final String shop},
  )) {
    return (l10n.orderPartCancelledNoticeTitle, l10n.orderPartCancelledNoticeBody(shop, order));
  }
  if ((item.type, item.data) case (
    'order_cancelled',
    {'order_number': final String order, 'shop': final String shop},
  )) {
    return (l10n.orderCancelledNoticeTitle, l10n.orderCancelledNoticeBody(shop, order));
  }
  if ((item.type, item.data) case ('order_received', {'order_number': final String order})) {
    return (l10n.orderReceivedNoticeTitle, l10n.orderReceivedNoticeBody(order));
  }
  if (item.type == 'return_update') {
    final title = switch (item.data['event']) {
      'requested' => l10n.returnNoticeRequested,
      'approved' => l10n.returnNoticeApproved,
      'rejected' => l10n.returnNoticeRejected,
      'shipped_back' => l10n.returnNoticeShippedBack,
      'replacement_shipped' => l10n.returnNoticeReplacementShipped,
      _ => l10n.returnNoticeReceived,
    };
    return (title, item.body);
  }
  if (item.type != 'content_removed') return (item.title, item.body);
  final reason = ContentReportReason.fromApi(item.data['reason'] ?? '');
  if (item.data['removed'] == 'chat_message') {
    return (
      l10n.contentRemovedChatTitle,
      l10n.contentRemovedChatBody(contentReportReasonLabel(l10n, reason)),
    );
  }
  final title = switch (item.data['removed']) {
    'review_photo' => l10n.contentRemovedPhotoTitle,
    'review_reply' => l10n.contentRemovedReplyTitle,
    'shop_news' => l10n.contentRemovedNewsTitle,
    'question' => l10n.contentRemovedQuestionTitle,
    _ => l10n.contentRemovedReviewTitle,
  };
  return (title, l10n.contentRemovedBody(contentReportReasonLabel(l10n, reason)));
}

/// A day the server names as 2027-01-31, in the user's language.
String _day(AppLocalizations l10n, String day) =>
    DateTime.tryParse(day)?.longDay(l10n.localeName) ?? day;

@visibleForTesting
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.title,
    required this.body,
    required this.type,
    required this.unread,
    required this.disabled,
    required this.onTap,
  });

  final String title;
  final String body;
  final String type;
  final bool unread;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: unread ? colors.primaryContainer.withValues(alpha: .45) : null,
      child: ListTile(
        enabled: !disabled,
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: .12),
          child: Icon(_iconFor(type), color: colors.primary),
        ),
        title: Text(title, style: TextStyle(fontWeight: unread ? .w900 : .w700)),
        subtitle: Padding(padding: const EdgeInsets.only(top: 5), child: Text(body)),
        trailing: unread
            ? Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: colors.primary, shape: .circle),
              )
            : null,
      ),
    );
  }

  IconData _iconFor(String type) => switch (type) {
    'payment' => Icons.payments_outlined,
    'shipment' => Icons.local_shipping_outlined,
    'low_stock' => Icons.inventory_2_outlined,
    'review_reminder' => Icons.rate_review_outlined,
    'cart_reminder' => Icons.shopping_cart_outlined,
    'points_expiring' => Icons.stars_rounded,
    'vouchers_expiring' => Icons.confirmation_number_outlined,
    'price_drop' => Icons.trending_down_rounded,
    'wishlist_flash_sale' => Icons.bolt_outlined,
    'content_removed' => Icons.outlined_flag_rounded,
    'return_update' => Icons.assignment_return_outlined,
    'ship_due' || 'order_late' => Icons.schedule_rounded,
    'order_cancelled' => Icons.cancel_outlined,
    'order_received' => Icons.inventory_rounded,
    'address_changed' => Icons.edit_location_alt_outlined,
    'new_sign_in' || 'email_changed' => Icons.gpp_maybe_outlined,
    'staff_invitation' => Icons.badge_outlined,
    'shop_news' => Icons.campaign_outlined,
    'chat_message' => Icons.chat_bubble_outline_rounded,
    _ => Icons.notifications_outlined,
  };
}

void _listenForMutationErrors(BuildContext context, WidgetRef ref) {
  ref.listen(growthMutationProvider.select((state) => state.errorSerialFor(.notification)), (
    previous,
    next,
  ) {
    if (next <= (previous ?? 0)) return;
    final error = ref.read(growthMutationProvider).errorFor(.notification);
    ref
        .read(appMessengerProvider)
        .show(context, friendlyError(error ?? StateError('Action failed'), context.l10n));
  });
}
