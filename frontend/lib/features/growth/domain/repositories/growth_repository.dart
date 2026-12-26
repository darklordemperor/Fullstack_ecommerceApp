import 'dart:typed_data';

import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

abstract interface class GrowthRepository {
  Future<List<ProductModel>> wishlist();
  Future<bool> isWishlisted(String productId);
  Future<void> addWishlist(String productId);
  Future<void> removeWishlist(String productId);

  /// Whether the customer waits for the sold-out product to be back in stock.
  Future<bool> isWaitingForRestock(String productId);
  Future<void> subscribeRestockAlert(String productId);
  Future<void> unsubscribeRestockAlert(String productId);
  Future<List<ProductModel>> recentlyViewed();
  Future<void> recordView(String productId);
  Future<ReviewPageModel> reviews(
    String productId, {
    int page = 1,
    ReviewOrder order = .newest,
    ReviewFilter filter = const ReviewFilter(),
  });
  Future<ReviewEligibilityModel> reviewEligibility(String productId);

  /// Saves the customer's review; [photos] (uploaded review photo URLs)
  /// replace the review's photos.
  Future<void> submitReview(
    String productId,
    int rating,
    String title,
    String body, {
    List<String> photos = const [],
  });
  Future<CouponQuoteModel> quoteCoupon(String code, List<CouponQuoteLineModel> lines);
  Future<CouponStackQuoteModel> quoteCouponStack(
    CouponSelectionModel selection,
    List<CouponQuoteLineModel> lines,
  );
  Future<NotificationPageModel> notifications();
  Future<void> markNotificationRead(String id);
  Future<void> markAllNotificationsRead();

  /// One page (1-based) of the customer's tickets, newest first.
  Future<PagedList<SupportTicketModel>> supportTickets({int page = 1});
  Future<void> createSupportTicket(String subject, String category, String message);
  Future<void> replySupportTicket(String id, String message);
  Future<void> sendSupportPhoto(String id, Uint8List bytes, String fileName);

  /// One page (1-based) of the customer's refund requests, newest first.
  Future<PagedList<RefundRequestModel>> refundRequests({int page = 1});
  Future<void> createRefundRequest(String orderId, String reason);
}
