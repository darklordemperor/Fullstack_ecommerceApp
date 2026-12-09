import 'dart:async';

import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/growth/data/repositories/growth_repository_impl.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/domain/repositories/growth_repository.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'growth_provider.g.dart';

@Riverpod(keepAlive: true)
GrowthRepository growthRepository(Ref ref) => GrowthRepositoryImpl(ref.watch(dioProvider));

@Riverpod(keepAlive: true)
Future<List<ProductModel>> wishlist(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(growthRepositoryProvider).wishlist();
}

@Riverpod(keepAlive: true)
Future<bool> wishlistStatus(Ref ref, String productId) {
  ref.watch(sessionEpochProvider);
  return ref.watch(growthRepositoryProvider).isWishlisted(productId);
}

@Riverpod(keepAlive: true)
Future<bool> restockAlertStatus(Ref ref, String productId) {
  ref.watch(sessionEpochProvider);
  return ref.watch(growthRepositoryProvider).isWaitingForRestock(productId);
}

@Riverpod(keepAlive: true)
Future<List<ProductModel>> recentlyViewed(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(growthRepositoryProvider).recentlyViewed();
}

@Riverpod(keepAlive: true)
Future<ReviewPageModel> reviews(Ref ref, String productId) =>
    ref.watch(growthRepositoryProvider).reviews(productId);

@riverpod
Future<ReviewEligibilityModel> reviewEligibility(
  Ref ref,
  String productId,
) {
  ref.watch(sessionEpochProvider);
  return ref.read(growthRepositoryProvider).reviewEligibility(productId);
}

@Riverpod(keepAlive: true)
Future<NotificationPageModel> notifications(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(growthRepositoryProvider).notifications();
}

/// The customer's support tickets, a page at a time.
@Riverpod(keepAlive: true)
class SupportTickets extends _$SupportTickets with PagedListNotifier<SupportTicketModel> {
  @override
  Future<PagedList<SupportTicketModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(growthRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<SupportTicketModel>> fetchPage(int page) =>
      ref.read(growthRepositoryProvider).supportTickets(page: page);

  @override
  Object keyOf(SupportTicketModel item) => item.id;
}

/// The customer's refund requests, a page at a time. While one is being
/// processed the loaded pages are re-fetched every 10 seconds.
@Riverpod(keepAlive: true)
class RefundRequests extends _$RefundRequests with PagedListNotifier<RefundRequestModel> {
  Timer? _refreshTimer;

  @override
  Future<PagedList<RefundRequestModel>> build() async {
    ref
      ..watch(sessionEpochProvider)
      ..watch(growthRepositoryProvider)
      ..onDispose(() => _refreshTimer?.cancel());
    final first = await firstPage();
    _scheduleRefresh(first);
    return first;
  }

  @override
  Future<PagedList<RefundRequestModel>> fetchPage(int page) =>
      ref.read(growthRepositoryProvider).refundRequests(page: page);

  @override
  Object keyOf(RefundRequestModel item) => item.id;

  void _scheduleRefresh(PagedList<RefundRequestModel> requests) {
    _refreshTimer?.cancel();
    if (!requests.items.any((request) => request.isProcessing)) return;
    _refreshTimer = Timer(const Duration(seconds: 10), () async {
      await reloadLoadedPages();
      final current = ref.mounted ? state.value : null;
      if (current != null) _scheduleRefresh(current);
    });
  }
}

enum GrowthOperation { wishlist, restockAlert, review, notification, support, refund }

class GrowthMutationState {
  const GrowthMutationState({
    this.running = const {},
    this.successSerials = const {},
    this.errorSerials = const {},
    this.errors = const {},
  });

  final Set<GrowthOperation> running;
  final Map<GrowthOperation, int> successSerials;
  final Map<GrowthOperation, int> errorSerials;
  final Map<GrowthOperation, Object> errors;

  bool isRunning(GrowthOperation operation) => running.contains(operation);
  int successSerialFor(GrowthOperation operation) => successSerials[operation] ?? 0;
  int errorSerialFor(GrowthOperation operation) => errorSerials[operation] ?? 0;
  Object? errorFor(GrowthOperation operation) => errors[operation];

  bool get isSubmitting => running.isNotEmpty;
  int get successSerial => successSerials.values.fold(0, (total, value) => total + value);
  int get errorSerial => errorSerials.values.fold(0, (total, value) => total + value);
  Object? get error => errors.values.lastOrNull;
}

@Riverpod(keepAlive: true)
class GrowthMutation extends _$GrowthMutation {
  @override
  GrowthMutationState build() {
    ref.watch(sessionEpochProvider);
    return const GrowthMutationState();
  }

  Future<void> toggleWishlist(
    String productId, {
    required bool wishlisted,
  }) async {
    await _run(GrowthOperation.wishlist, () async {
      if (wishlisted) {
        await ref.read(growthRepositoryProvider).removeWishlist(productId);
      } else {
        await ref.read(growthRepositoryProvider).addWishlist(productId);
      }
      ref.invalidate(wishlistProvider);
      ref.invalidate(wishlistStatusProvider(productId));
    });
  }

  /// Starts or stops waiting for a sold-out product to be back in stock.
  Future<void> toggleRestockAlert(
    String productId, {
    required bool subscribed,
  }) async {
    await _run(GrowthOperation.restockAlert, () async {
      if (subscribed) {
        await ref.read(growthRepositoryProvider).unsubscribeRestockAlert(productId);
      } else {
        await ref.read(growthRepositoryProvider).subscribeRestockAlert(productId);
      }
      ref.invalidate(restockAlertStatusProvider(productId));
    });
  }

  Future<void> recordView(String productId) async {
    try {
      await ref.read(growthRepositoryProvider).recordView(productId);
      ref.invalidate(recentlyViewedProvider);
    } catch (_) {
      // Product detail remains usable if history telemetry is unavailable.
    }
  }

  Future<void> submitReview(
    String productId,
    int rating,
    String title,
    String body, {
    List<String> photos = const [],
  }) async {
    await _run(GrowthOperation.review, () async {
      await ref
          .read(growthRepositoryProvider)
          .submitReview(productId, rating, title, body, photos: photos);
      ref.invalidate(reviewsProvider(productId));
    });
  }

  Future<void> markNotificationRead(String id) async {
    await _run(GrowthOperation.notification, () async {
      await ref.read(growthRepositoryProvider).markNotificationRead(id);
      ref.invalidate(notificationsProvider);
    });
  }

  Future<void> markAllNotificationsRead() async {
    await _run(GrowthOperation.notification, () async {
      await ref.read(growthRepositoryProvider).markAllNotificationsRead();
      ref.invalidate(notificationsProvider);
    });
  }

  Future<void> createSupportTicket(
    String subject,
    String category,
    String message,
  ) async {
    await _run(GrowthOperation.support, () async {
      await ref.read(growthRepositoryProvider).createSupportTicket(subject, category, message);
      ref.invalidate(supportTicketsProvider);
    });
  }

  Future<void> replySupportTicket(String id, String message) async {
    await _run(GrowthOperation.support, () async {
      await ref.read(growthRepositoryProvider).replySupportTicket(id, message);
      ref.invalidate(supportTicketsProvider);
    });
  }

  Future<void> createRefundRequest(String orderId, String reason) async {
    await _run(GrowthOperation.refund, () async {
      await ref.read(growthRepositoryProvider).createRefundRequest(orderId, reason);
      ref.invalidate(refundRequestsProvider);
    });
  }

  Future<void> _run(
    GrowthOperation operation,
    Future<void> Function() action,
  ) async {
    if (state.isRunning(operation)) return;
    state = GrowthMutationState(
      running: {...state.running, operation},
      successSerials: state.successSerials,
      errorSerials: state.errorSerials,
      errors: {...state.errors}..remove(operation),
    );
    try {
      await action();
      final latest = state;
      state = GrowthMutationState(
        running: {...latest.running}..remove(operation),
        successSerials: {
          ...latest.successSerials,
          operation: latest.successSerialFor(operation) + 1,
        },
        errorSerials: latest.errorSerials,
        errors: latest.errors,
      );
    } catch (error) {
      final latest = state;
      state = GrowthMutationState(
        running: {...latest.running}..remove(operation),
        successSerials: latest.successSerials,
        errorSerials: {
          ...latest.errorSerials,
          operation: latest.errorSerialFor(operation) + 1,
        },
        errors: {...latest.errors, operation: error},
      );
    }
  }
}

class CouponState {
  const CouponState({this.quote, this.isApplying = false, this.error});

  final CouponQuoteModel? quote;
  final bool isApplying;
  final Object? error;
}

@Riverpod(keepAlive: true)
class Coupon extends _$Coupon {
  @override
  CouponState build() {
    ref.watch(sessionEpochProvider);
    return const CouponState();
  }

  Future<void> apply(
    String code,
    List<CouponQuoteLineModel> lines,
  ) async {
    if (state.isApplying) return;
    state = const CouponState(isApplying: true);
    try {
      final quote = await ref.read(growthRepositoryProvider).quoteCoupon(code, lines);
      state = CouponState(quote: quote);
    } catch (error) {
      state = CouponState(error: error);
    }
  }

  void clear() => state = const CouponState();
}
