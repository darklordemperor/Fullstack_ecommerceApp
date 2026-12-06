import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The inbox. The list is kept for the session (the home bell counts from
/// it), so opening the screen reloads it: notifications the server wrote
/// meanwhile, such as back-in-stock alerts, show without pulling to refresh.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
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
    final notifications = ref.watch(notificationsProvider);
    final submitting = ref.watch(
      growthMutationProvider.select(
        (state) => state.isRunning(GrowthOperation.notification),
      ),
    );
    _listenForMutationErrors(context, ref);
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(context.l10n.notifications),
        actions: [
          TextButton(
            onPressed: submitting || (notifications.value?.unreadCount ?? 0) == 0
                ? null
                : () => ref.read(growthMutationProvider.notifier).markAllNotificationsRead(),
            child: Text(context.l10n.readAll),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(notificationsProvider.future),
          child: notifications.when(
            loading: () => const AppSkeletonList(),
            error: (error, _) => AppErrorState(
              message: friendlyError(error),
              onRetry: () => ref.invalidate(notificationsProvider),
            ),
            data: (page) {
              if (page.items.isEmpty) {
                return ListView(
                  children: [
                    SizedBox(height: MediaQuery.sizeOf(context).height * .18),
                    AppEmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: context.l10n.noNotifications,
                      message: context.l10n.paymentAndShippingUpdatesWillAppear,
                    ),
                  ],
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: page.items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, index) => NotificationTile(
                  title: page.items[index].title,
                  body: page.items[index].body,
                  type: page.items[index].type,
                  unread: page.items[index].isUnread,
                  disabled: submitting,
                  onTap: () {
                    final item = page.items[index];
                    if (item.isUnread) {
                      unawaited(
                        ref.read(growthMutationProvider.notifier).markNotificationRead(item.id),
                      );
                    }
                    if (item.productIdToOpen case final productId?) {
                      unawaited(ProductDetailRoute(id: productId).push<void>(context));
                    }
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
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
          style: TextStyle(
            fontWeight: unread ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(body),
        ),
        trailing: unread
            ? Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
              )
            : null,
      ),
    );
  }

  IconData _iconFor(String type) => switch (type) {
        'payment' => Icons.payments_outlined,
        'shipment' => Icons.local_shipping_outlined,
        _ => Icons.notifications_outlined,
      };
}

void _listenForMutationErrors(BuildContext context, WidgetRef ref) {
  ref.listen(
    growthMutationProvider.select(
      (state) => state.errorSerialFor(GrowthOperation.notification),
    ),
    (previous, next) {
      if (next <= (previous ?? 0)) return;
      final error = ref.read(growthMutationProvider).errorFor(GrowthOperation.notification);
      ref
          .read(appMessengerProvider)
          .show(context, friendlyError(error ?? StateError('Action failed')));
    },
  );
}
