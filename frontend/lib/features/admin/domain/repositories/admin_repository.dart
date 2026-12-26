import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/reported_content.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/entities/flash_sale_model.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';

/// Domain contract for platform administration reads and moderation actions.
abstract interface class AdminRepository {
  Future<Map<String, dynamic>> stats();

  /// One page (1-based) of each list, newest first. The server applies
  /// [search] to every record, so later pages hold the remaining matches.
  Future<PagedList<UserModel>> users({
    int page = 1,
    String search = '',
    AdminUserStatus status = .all,
  });
  Future<PagedList<ProductModel>> products({int page = 1, String search = ''});
  Future<PagedList<OrderModel>> orders({int page = 1, String search = ''});
  Future<void> setBanned(String userId, {required bool banned});
  Future<void> approveSeller(String userId);
  Future<void> deleteProduct(String productId);

  /// Support tickets, a page at a time, narrowed to [filter].
  Future<PagedList<SupportTicketModel>> supportTickets({
    int page = 1,
    AdminTicketFilter filter = .all,
  });
  Future<void> replyTicket(String ticketId, String message);
  Future<void> updateTicket(String ticketId, {required String status, required String priority});

  /// Refund requests, a page at a time, narrowed to [filter].
  Future<PagedList<RefundRequestModel>> refundRequests({
    int page = 1,
    AdminRefundFilter filter = .all,
  });
  Future<void> resolveRefund(String refundId, AdminRefundDecision decision, String note);

  /// Schedules a provider status lookup; it never refunds a second time.
  Future<void> recheckRefund(String refundId);

  /// Product questions, a page at a time; the server applies [search].
  Future<PagedList<ProductQuestionModel>> questions({int page = 1, String search = ''});

  /// Removes a question (audited); the asker is told [reason].
  Future<void> removeQuestion(String questionId, {ContentReportReason reason = .other});

  /// Reported reviews and questions with [filter]'s status, a page at a time.
  Future<PagedList<ReportedContentModel>> reports({int page = 1, AdminReportFilter filter = .open});

  /// Every shop's returns with [filter]'s status, a page at a time (read only).
  Future<PagedList<ReturnRequestModel>> returns({int page = 1, AdminReturnFilter filter = .open});

  /// Closes an item's open reports and keeps the item (audited).
  Future<void> dismissReports(ContentReportTarget target, String targetId);

  /// Removes a review (audited); the author is told [reason].
  Future<void> removeReview(String reviewId, ContentReportReason reason);

  /// Removes one photo from a review (audited); the author is told [reason].
  Future<void> removeReviewPhoto(String reviewId, String url, ContentReportReason reason);

  /// Removes the shop's reply from a review (audited); the review stays.
  Future<void> removeReviewReply(String reviewId, ContentReportReason reason);

  /// Removes a reported chat message (audited): it stays in the chat as
  /// removed and the author is told [reason].
  Future<void> removeChatMessage(String messageId, ContentReportReason reason);

  /// Takes a shop's message to its followers down; the shop is told why.
  Future<void> removeShopNews(String newsId, ContentReportReason reason);

  /// Every seller's flash sales, a page at a time, narrowed to [filter].
  Future<PagedList<FlashSaleModel>> flashSales({int page = 1, AdminFlashSaleFilter filter = .all});
  Future<void> cancelFlashSale(String saleId);
}
