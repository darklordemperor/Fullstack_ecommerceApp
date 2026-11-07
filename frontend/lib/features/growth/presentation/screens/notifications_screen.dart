import 'dart:async';

import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
        title: Text(tr(ref, 'Notifications', 'การแจ้งเตือน')),
        actions: [
          TextButton(
            onPressed: submitting || (notifications.value?.unreadCount ?? 0) == 0
                ? null
                : () => ref.read(growthMutationProvider.notifier).markAllNotificationsRead(),
            child: Text(tr(ref, 'Read all', 'อ่านทั้งหมด')),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(notificationsProvider.future),
          child: notifications.when(
            loading: () => const Center(child: CircularProgressIndicator()),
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
                      title: tr(ref, 'No notifications', 'ยังไม่มีการแจ้งเตือน'),
                      message: tr(
                        ref,
                        'Payment and shipping updates will appear here.',
                        'สถานะการชำระเงินและการจัดส่งจะแสดงที่นี่',
                      ),
                    ),
                  ],
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: page.items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, index) => _NotificationTile(
                  notification: page.items[index],
                  disabled: submitting,
                  onTap: () {
                    final item = page.items[index];
                    if (item.isUnread) {
                      unawaited(
                        ref.read(growthMutationProvider.notifier).markNotificationRead(item.id),
                      );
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

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.disabled,
    required this.onTap,
  });

  final AppNotificationModel notification;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: notification.isUnread ? colors.primaryContainer.withValues(alpha: .45) : null,
      child: ListTile(
        enabled: !disabled,
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: .12),
          child: Icon(_iconFor(notification.type), color: colors.primary),
        ),
        title: Text(
          notification.title,
          style: TextStyle(
            fontWeight: notification.isUnread ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(notification.body),
        ),
        trailing: notification.isUnread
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(error ?? StateError('Action failed'))),
        ),
      );
    },
  );
}
