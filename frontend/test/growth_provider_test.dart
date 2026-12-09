import 'dart:async';

import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/domain/repositories/growth_repository.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/coupon_stack_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('restock alert toggles and refreshes its status', () async {
    final repository = _GrowthRepository();
    final container = ProviderContainer(
      overrides: [growthRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final status = restockAlertStatusProvider('serum');
    final subscription = container.listen(status, (_, __) {});
    addTearDown(subscription.close);

    expect(await container.read(status.future), isFalse);
    await container
        .read(growthMutationProvider.notifier)
        .toggleRestockAlert('serum', subscribed: false);
    expect(repository.restockWaiting, {'serum'});
    expect(await container.read(status.future), isTrue);

    await container
        .read(growthMutationProvider.notifier)
        .toggleRestockAlert('serum', subscribed: true);
    expect(repository.restockWaiting, isEmpty);
    expect(await container.read(status.future), isFalse);
    expect(container.read(growthMutationProvider).isRunning(GrowthOperation.restockAlert), isFalse);
  });

  test('product notifications point at the product to open', () {
    AppNotificationModel notification(String type, Map<String, Object?> data) =>
        AppNotificationModel.fromJson({'id': 'n1', 'type': type, 'data': data});

    expect(notification('back_in_stock', {'product_id': 'p1'}).productIdToOpen, 'p1');
    expect(notification('back_in_stock', {}).productIdToOpen, isNull);
    expect(notification('product', {'product_id': 'p1'}).productIdToOpen, isNull);
    expect(notification('question_answered', {'product_id': 'p2'}).productIdToOpen, 'p2');
    expect(notification('product_question', {'product_id': 'p3'}).productIdToOpen, 'p3');
    expect(notification('price_drop', {'product_id': 'p4'}).productIdToOpen, 'p4');
    expect(notification('wishlist_flash_sale', {'product_id': 'p5'}).productIdToOpen, 'p5');
  });

  test('coupon quote is stored only after repository validation', () async {
    final repository = _GrowthRepository();
    final container = ProviderContainer(
      overrides: [
        growthRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    await container.read(couponProvider.notifier).apply(
      'SAVE10',
      const [
        CouponQuoteLineModel(productId: 'p1', quantity: 2),
      ],
    );

    final state = container.read(couponProvider);
    expect(state.quote?.code, 'SAVE10');
    expect(state.quote?.discountSatang, 1000);
    expect(repository.quotedLines.single.productId, 'p1');
    expect(repository.quotedLines.single.quantity, 2);

    container.read(couponProvider.notifier).clear();
    expect(container.read(couponProvider).quote, isNull);
  });

  test('coupon stack keeps seller first and platform funding separate', () async {
    final repository = _GrowthRepository();
    final container = ProviderContainer(
      overrides: [
        growthRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    await container.read(couponStackProvider.notifier).apply(
      const CouponSelectionModel(
        sellerCode: 'SHOP10',
        platformCode: 'SAVE10',
      ),
      const [CouponQuoteLineModel(productId: 'p1', quantity: 1)],
    );

    final quote = container.read(couponStackProvider).requireValue!;
    expect(
      quote.applications.map((application) => application.ownerType),
      ['seller', 'platform'],
    );
    expect(quote.sellerDiscountSatang, 1000);
    expect(quote.platformDiscountSatang, 900);
    expect(quote.totalSatang, 8100);
    expect(quote.selection.sellerCode, 'SHOP10');
    expect(quote.selection.platformCode, 'SAVE10');
  });

  test('review mutation preserves verified-purchase repository boundary', () async {
    final repository = _GrowthRepository();
    final container = ProviderContainer(
      overrides: [
        growthRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(growthMutationProvider.notifier)
        .submitReview('p1', 5, 'Excellent', 'Delivered as expected', photos: ['/media/r.jpg']);

    expect(repository.reviewProductId, 'p1');
    expect(repository.reviewRating, 5);
    expect(repository.reviewPhotos, ['/media/r.jpg']);
    expect(container.read(growthMutationProvider).successSerial, 1);
  });

  test('review eligibility provider exposes delivered-purchase gate', () async {
    final repository = _GrowthRepository();
    final container = ProviderContainer(
      overrides: [
        growthRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final eligibility = await container.read(reviewEligibilityProvider('p1').future);

    expect(eligibility.eligible, isFalse);
    expect(eligibility.reason, 'delivered_purchase_required');
    expect(repository.eligibilityProductId, 'p1');
  });

  test('unrelated growth mutations run independently', () async {
    final repository = _GrowthRepository();
    final supportGate = Completer<void>();
    repository.supportGate = supportGate;
    final container = ProviderContainer(
      overrides: [
        growthRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final support = container
        .read(growthMutationProvider.notifier)
        .createSupportTicket('Order help', 'order', 'Please check my order');
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(growthMutationProvider).isRunning(GrowthOperation.support),
      isTrue,
    );

    await container
        .read(growthMutationProvider.notifier)
        .submitReview('p1', 5, 'Excellent', 'Delivered as expected');

    final duringSupport = container.read(growthMutationProvider);
    expect(duringSupport.successSerialFor(GrowthOperation.review), 1);
    expect(duringSupport.isRunning(GrowthOperation.support), isTrue);

    supportGate.complete();
    await support;
    expect(
      container.read(growthMutationProvider).successSerialFor(GrowthOperation.support),
      1,
    );
  });

  test('notification and refund payloads parse risk and unread state', () {
    final notifications = NotificationPageModel.fromJson({
      'items': [
        {
          'id': 'n1',
          'type': 'shipment',
          'title': 'Order shipped',
          'body': 'Tracking is ready',
          'data': {'order_id': 'o1'},
          'created_at': '2026-07-23T08:00:00Z',
        },
      ],
      'meta': {
        'page': 1,
        'limit': 20,
        'total': 1,
        'total_pages': 1,
        'has_next': false,
        'has_previous': false,
      },
      'unread_count': 1,
    });
    final refund = RefundRequestModel.fromJson({
      'id': 'r1',
      'order_id': 'o1',
      'reason': 'Damaged',
      'status': 'manual_review',
      'risk_score': 60,
      'risk_signals': ['repeat_refund_request'],
      'amount_satang': 19900,
      'currency': 'thb',
      'payment_provider': 'stripe',
      'payment_reference': 'pi_paid_42',
      'provider_refund_id': 're_test_42',
      'provider_status': 'pending',
      'next_reconcile_at': '2026-07-23T08:10:00Z',
      'created_at': '2026-07-23T08:00:00Z',
      'updated_at': '2026-07-23T08:01:00Z',
    });

    expect(notifications.items.single.isUnread, isTrue);
    expect(notifications.unreadCount, 1);
    expect(refund.riskScore, 60);
    expect(refund.riskSignals, ['repeat_refund_request']);
    expect(refund.amountSatang, 19900);
    expect(refund.providerRefundId, 're_test_42');
    expect(refund.nextReconcileAt, DateTime.utc(2026, 7, 23, 8, 10));
  });
}

class _GrowthRepository implements GrowthRepository {
  Completer<void>? supportGate;
  List<CouponQuoteLineModel> quotedLines = const [];
  String? reviewProductId;
  int? reviewRating;
  List<String>? reviewPhotos;
  String? eligibilityProductId;

  @override
  Future<void> addWishlist(String productId) async {}

  @override
  Future<void> createRefundRequest(String orderId, String reason) async {}

  @override
  Future<void> createSupportTicket(
    String subject,
    String category,
    String message,
  ) async {
    await supportGate?.future;
  }

  @override
  Future<bool> isWishlisted(String productId) async => false;

  final restockWaiting = <String>{};

  @override
  Future<bool> isWaitingForRestock(String productId) async => restockWaiting.contains(productId);

  @override
  Future<void> subscribeRestockAlert(String productId) async => restockWaiting.add(productId);

  @override
  Future<void> unsubscribeRestockAlert(String productId) async => restockWaiting.remove(productId);

  @override
  Future<void> markAllNotificationsRead() async {}

  @override
  Future<void> markNotificationRead(String id) async {}

  @override
  Future<NotificationPageModel> notifications() async => const NotificationPageModel(
        items: [],
        meta: PageMetaModel.empty,
        unreadCount: 0,
      );

  @override
  Future<CouponQuoteModel> quoteCoupon(
    String code,
    List<CouponQuoteLineModel> lines,
  ) async {
    quotedLines = lines;
    const subtotalSatang = 10000;
    return CouponQuoteModel(
      code: code,
      subtotalSatang: subtotalSatang,
      discountSatang: 1000,
      totalSatang: subtotalSatang - 1000,
    );
  }

  @override
  Future<CouponStackQuoteModel> quoteCouponStack(
    CouponSelectionModel selection,
    List<CouponQuoteLineModel> lines,
  ) async {
    quotedLines = lines;
    return CouponStackQuoteModel(
      applications: [
        if (selection.sellerCode case final code?)
          CouponQuoteModel(
            code: code,
            ownerType: 'seller',
            fundedBy: 'seller',
            stackingGroup: 'seller',
            subtotalSatang: 10000,
            eligibleSubtotalSatang: 10000,
            discountSatang: 1000,
            totalSatang: 9000,
          ),
        if (selection.platformCode case final code?)
          CouponQuoteModel(
            code: code,
            ownerType: 'platform',
            fundedBy: 'platform',
            stackingGroup: 'platform',
            subtotalSatang: 9000,
            eligibleSubtotalSatang: 9000,
            discountSatang: 900,
            totalSatang: 8100,
          ),
      ],
      subtotalSatang: 10000,
      sellerDiscountSatang: selection.sellerCode == null ? 0 : 1000,
      platformDiscountSatang: selection.platformCode == null ? 0 : 900,
      totalDiscountSatang:
          (selection.sellerCode == null ? 0 : 1000) + (selection.platformCode == null ? 0 : 900),
      totalSatang: selection.sellerCode != null && selection.platformCode != null ? 8100 : 9000,
    );
  }

  @override
  Future<List<ProductModel>> recentlyViewed() async => const [];

  @override
  Future<void> recordView(String productId) async {}

  @override
  Future<ReviewEligibilityModel> reviewEligibility(String productId) async {
    eligibilityProductId = productId;
    return const ReviewEligibilityModel(
      eligible: false,
      reason: 'delivered_purchase_required',
    );
  }

  @override
  Future<PagedList<RefundRequestModel>> refundRequests({int page = 1}) async => const PagedList([]);

  @override
  Future<void> removeWishlist(String productId) async {}

  @override
  Future<void> replySupportTicket(String id, String message) async {}

  @override
  Future<ReviewPageModel> reviews(String productId, {int page = 1}) async => const ReviewPageModel(
        items: [],
        meta: PageMetaModel.empty,
        average: 0,
        count: 0,
      );

  @override
  Future<void> submitReview(
    String productId,
    int rating,
    String title,
    String body, {
    List<String> photos = const [],
  }) async {
    reviewProductId = productId;
    reviewRating = rating;
    reviewPhotos = photos;
  }

  @override
  Future<PagedList<SupportTicketModel>> supportTickets({int page = 1}) async => const PagedList([]);

  @override
  Future<List<ProductModel>> wishlist() async => const [];
}
