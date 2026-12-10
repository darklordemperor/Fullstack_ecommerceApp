import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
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
  void initState() {
    super.initState();
    // Providers cannot change while the tree builds; reload after the first
    // frame. The cached items stay visible while it loads.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) ref.invalidate(notificationsProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final notifications = ref.watch(notificationsProvider);
    final submitting = ref.watch(
      growthMutationProvider.select((state) => state.isRunning(GrowthOperation.notification)),
    );
    _listenForMutationErrors(context, ref);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notifications, overflow: TextOverflow.ellipsis),
        actions: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: TextButton(
              onPressed: submitting || (notifications.value?.unreadCount ?? 0) == 0
                  ? null
                  : () => ref.read(growthMutationProvider.notifier).markAllNotificationsRead(),
              child: Text(l10n.readAll, maxLines: 1, overflow: TextOverflow.ellipsis),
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
              padding: const EdgeInsets.all(16),
              children: [
                PushSettingsToggleHeader(
                  expanded: _showPushSettings,
                  onToggle: () => setState(() => _showPushSettings = !_showPushSettings),
                ),
                const SizedBox(height: 16),
                AppErrorState(
                  message: friendlyError(error),
                  onRetry: () => ref.invalidate(notificationsProvider),
                ),
              ],
            ),
            data: (page) {
              if (page.items.isEmpty) {
                return ListView(
                  padding: const EdgeInsets.all(16),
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
                padding: const EdgeInsets.all(16),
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
                      if (item.productIdToOpen case final productId?) {
                        unawaited(ProductDetailRoute(id: productId).push<void>(context));
                      } else if (item.conversationIdToOpen case final conversationId?) {
                        unawaited(
                          ChatRoute(
                            id: conversationId,
                            title: item.data['from'] ?? '',
                            seller: item.data['side'] == 'seller',
                          ).push<void>(context),
                        );
                      } else if (item.opensShopReturns case final seller?) {
                        unawaited(ReturnsRoute(seller: seller).push<void>(context));
                      }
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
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

/// The title and body to show: the app words content removals in the
/// user's language; other notifications keep the server's text.
(String, String) notificationText(AppLocalizations l10n, AppNotificationModel item) {
  if (item.type == 'chat_message' && (item.data['from'] ?? '').isNotEmpty) {
    return (l10n.chatNotificationTitle(item.data['from']!), item.body);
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
    'question' => l10n.contentRemovedQuestionTitle,
    _ => l10n.contentRemovedReviewTitle,
  };
  return (title, l10n.contentRemovedBody(contentReportReasonLabel(l10n, reason)));
}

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
        title: Text(
          title,
          style: TextStyle(fontWeight: unread ? FontWeight.w900 : FontWeight.w700),
        ),
        subtitle: Padding(padding: const EdgeInsets.only(top: 5), child: Text(body)),
        trailing: unread
            ? Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
              )
            : null,
      ),
    );
  }

  IconData _iconFor(String type) => switch (type) {
    'payment' => Icons.payments_outlined,
    'shipment' => Icons.local_shipping_outlined,
    'price_drop' => Icons.trending_down_rounded,
    'wishlist_flash_sale' => Icons.bolt_outlined,
    'content_removed' => Icons.outlined_flag_rounded,
    'return_update' => Icons.assignment_return_outlined,
    'chat_message' => Icons.chat_bubble_outline_rounded,
    _ => Icons.notifications_outlined,
  };
}

void _listenForMutationErrors(BuildContext context, WidgetRef ref) {
  ref.listen(
    growthMutationProvider.select((state) => state.errorSerialFor(GrowthOperation.notification)),
    (previous, next) {
      if (next <= (previous ?? 0)) return;
      final error = ref.read(growthMutationProvider).errorFor(GrowthOperation.notification);
      ref
          .read(appMessengerProvider)
          .show(context, friendlyError(error ?? StateError('Action failed')));
    },
  );
}
