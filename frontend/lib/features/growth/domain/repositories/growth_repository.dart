import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

abstract interface class GrowthRepository {
  Future<List<ProductModel>> wishlist();
  Future<bool> isWishlisted(String productId);
  Future<void> addWishlist(String productId);
  Future<void> removeWishlist(String productId);
  Future<List<ProductModel>> recentlyViewed();
  Future<void> recordView(String productId);
  Future<ReviewPageModel> reviews(String productId, {int page = 1});
  Future<ReviewEligibilityModel> reviewEligibility(String productId);
  Future<void> submitReview(
    String productId,
    int rating,
    String title,
    String body,
  );
  Future<CouponQuoteModel> quoteCoupon(
    String code,
    List<CouponQuoteLineModel> lines,
  );
  Future<CouponStackQuoteModel> quoteCouponStack(
    CouponSelectionModel selection,
    List<CouponQuoteLineModel> lines,
  );
  Future<NotificationPageModel> notifications();
  Future<void> markNotificationRead(String id);
  Future<void> markAllNotificationsRead();
  Future<List<SupportTicketModel>> supportTickets();
  Future<void> createSupportTicket(
    String subject,
    String category,
    String message,
  );
  Future<void> replySupportTicket(String id, String message);
  Future<List<RefundRequestModel>> refundRequests();
  Future<void> createRefundRequest(String orderId, String reason);
}
