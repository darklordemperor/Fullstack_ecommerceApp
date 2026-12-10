import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/app_router.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_target.dart';
import 'package:ecommerce_frontend/features/push/presentation/providers/push_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Mounts root push listeners inside the app shell builder so [ShopApp] stays
/// declarative while foreground messages show a snackbar and tapped pushes
/// navigate through typed routes.
class PushBootstrap extends ConsumerWidget {
  const PushBootstrap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep the lifecycle notifier active for the lifetime of the app shell.
    ref.watch(pushLifecycleProvider.select((state) => state.registeredToken));

    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next is Authenticated) {
        final switchedUser = previous is! Authenticated || previous.user.id != next.user.id;
        if (switchedUser) {
          unawaited(ref.read(pushLifecycleProvider.notifier).syncForSignedInUser());
        }
      }
    });

    ref.listen<int>(
      pushLifecycleProvider.select((state) => state.foregroundSerial),
      (previous, next) {
        if (next <= (previous ?? 0)) return;
        final message = ref.read(pushLifecycleProvider).lastForegroundMessage;
        if (message == null) return;
        ref.invalidate(notificationsProvider);
        final text = message.displayText;
        if (text.isEmpty) return;
        final l10n = context.l10n;
        final target = PushTarget.fromData(message.data);
        ref.read(appMessengerProvider).show(
              context,
              text,
              action: SnackBarAction(
                label: l10n.pushOpenAction,
                onPressed: () => _openTarget(target),
              ),
            );
      },
    );

    ref.listen<int>(
      pushLifecycleProvider.select((state) => state.targetSerial),
      (previous, next) {
        if (next <= (previous ?? 0)) return;
        final target = ref.read(pushLifecycleProvider).pendingTarget;
        if (target == null) return;
        _openTarget(target);
      },
    );

    return child;
  }

  /// This widget sits above the router, so it navigates from the root
  /// navigator's context. Before the first frame there is none yet: retry
  /// once the frame is drawn.
  void _openTarget(PushTarget target, {bool retry = true}) {
    final navigatorContext = rootNavigatorKey.currentContext;
    if (navigatorContext == null) {
      if (retry) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _openTarget(target, retry: false),
        );
      }
      return;
    }
    switch (target) {
      case ProductPushTarget(:final productId):
        unawaited(ProductDetailRoute(id: productId).push<void>(navigatorContext));
      case OrderPushTarget(:final orderId):
        unawaited(OrderDetailRoute(id: orderId).push<void>(navigatorContext));
      case OrdersPushTarget():
        unawaited(const OrdersRoute().push<void>(navigatorContext));
      // A tab of the main shell: switch to it. A push would stack a second
      // shell on the root navigator.
      case NotificationsPushTarget():
        const NotificationsRoute().go(navigatorContext);
    }
  }
}
