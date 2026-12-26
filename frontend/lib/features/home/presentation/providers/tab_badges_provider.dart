import 'dart:async';

import 'package:ecommerce_frontend/core/lifecycle/app_shown.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/home/data/repositories/tab_badge_repository_impl.dart';
import 'package:ecommerce_frontend/features/home/domain/entities/tab_badge_counts.dart';
import 'package:ecommerce_frontend/features/home/domain/repositories/tab_badge_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tab_badges_provider.g.dart';

@Riverpod(keepAlive: true)
TabBadgeRepository tabBadgeRepository(Ref ref) => TabBadgeRepositoryImpl(ref.read(dioProvider));

/// The numbers on the tab bar. They come from one small request, so that the
/// app starts without the cart and the notifications; once those are loaded
/// they tell their own number.
@Riverpod(keepAlive: true)
class TabBadges extends _$TabBadges {
  /// Counts the numbers told while a request ran: they are newer than its
  /// answer.
  int _cartChanges = 0;
  int _notificationChanges = 0;

  @override
  TabBadgeCounts build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(authProvider.select((auth) => auth.isLoggedIn))
      // Something may have arrived while the app was in the background.
      ..listen(appShownProvider, (_, shown) {
        if (shown) unawaited(reload());
      });
    unawaited(reload());
    return const TabBadgeCounts();
  }

  Future<void> reload() async {
    // Signing out starts a new session too, one without numbers.
    if (!ref.read(authProvider).isLoggedIn) return;
    final repository = ref.read(tabBadgeRepositoryProvider);
    final session = ref.read(sessionEpochProvider);
    final (cart, notifications) = (_cartChanges, _notificationChanges);
    try {
      final counts = await repository.counts();
      if (!ref.mounted) return;
      if (ref.read(sessionEpochProvider) != session) return;
      state = TabBadgeCounts(
        cartProducts: cart == _cartChanges ? counts.cartProducts : state.cartProducts,
        unreadNotifications: notifications == _notificationChanges
            ? counts.unreadNotifications
            : state.unreadNotifications,
      );
    } on Exception catch (error) {
      // The tabs work without their numbers.
      debugPrint('Tab counts not loaded: $error');
    }
  }

  void showCart(int products) {
    _cartChanges++;
    state = TabBadgeCounts(cartProducts: products, unreadNotifications: state.unreadNotifications);
  }

  void showNotifications(int unread) {
    _notificationChanges++;
    state = TabBadgeCounts(cartProducts: state.cartProducts, unreadNotifications: unread);
  }
}
