import 'dart:async';

import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_target.dart';
import 'package:ecommerce_frontend/features/push/presentation/providers/push_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Opens tapped push notifications from inside the signed-in shell, below
/// the router, so it navigates with typed routes from its own context. A
/// target that arrived before the shell was built (a cold start, or a tap
/// while signed out) opens once the shell appears.
class PushTargetListener extends ConsumerStatefulWidget {
  const PushTargetListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PushTargetListener> createState() => _PushTargetListenerState();
}

class _PushTargetListenerState extends ConsumerState<PushTargetListener> {
  @override
  void initState() {
    super.initState();
    // A target may already be waiting. Navigating while the shell is being
    // built is not allowed, so open it in the microtask after this build.
    scheduleMicrotask(_openPending);
  }

  void _openPending() {
    final context = this.context;
    if (!context.mounted) return;
    final target = ref.read(pushLifecycleProvider).pendingTarget;
    if (target == null) return;
    ref.read(pushLifecycleProvider.notifier).consumeTarget();
    switch (target) {
      case ProductPushTarget(:final productId):
        unawaited(ProductDetailRoute(id: productId).push<void>(context));
      case LowStockPushTarget(:final productId):
        unawaited(SellerProductFormRoute(id: productId).push<void>(context));
      case OrderPushTarget(:final orderId):
        unawaited(OrderDetailRoute(id: orderId).push<void>(context));
      case OrdersPushTarget():
        unawaited(const OrdersRoute().push<void>(context));
      case PointsPushTarget():
        unawaited(const PointsRoute().push<void>(context));
      case VouchersPushTarget():
        unawaited(const VoucherWalletRoute().push<void>(context));
      // Tabs of this shell: switch to them rather than stacking a second shell.
      case CartPushTarget():
        const CartRoute().go(context);
      case NotificationsPushTarget():
        ref.invalidate(notificationsProvider);
        const NotificationsRoute().go(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      pushLifecycleProvider.select((state) => state.targetSerial),
      (previous, next) => scheduleMicrotask(_openPending),
    );
    return widget.child;
  }
}
