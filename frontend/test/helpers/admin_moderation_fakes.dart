import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/reported_content.dart';
import 'package:ecommerce_frontend/features/admin/domain/repositories/admin_repository.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/entities/flash_sale_model.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';

/// Empty moderation queues and no-op actions, for admin repository fakes
/// whose tests do not touch support, refunds, questions, reports or flash sales.
mixin EmptyAdminModerationMixin implements AdminRepository {
  @override
  Future<PagedList<ReturnRequestModel>> returns({
    int page = 1,
    AdminReturnFilter filter = .open,
  }) async => const PagedList([]);

  @override
  Future<PagedList<SupportTicketModel>> supportTickets({
    int page = 1,
    AdminTicketFilter filter = .all,
  }) async => const PagedList([]);

  @override
  Future<void> replyTicket(String ticketId, String message) async {}

  @override
  Future<void> updateTicket(
    String ticketId, {
    required String status,
    required String priority,
  }) async {}

  @override
  Future<PagedList<RefundRequestModel>> refundRequests({
    int page = 1,
    AdminRefundFilter filter = .all,
  }) async => const PagedList([]);

  @override
  Future<void> resolveRefund(String refundId, AdminRefundDecision decision, String note) async {}

  @override
  Future<void> recheckRefund(String refundId) async {}

  @override
  Future<PagedList<ProductQuestionModel>> questions({int page = 1, String search = ''}) async =>
      const PagedList([]);

  @override
  Future<void> removeQuestion(String questionId, {ContentReportReason reason = .other}) async {}

  @override
  Future<PagedList<ReportedContentModel>> reports({
    int page = 1,
    AdminReportFilter filter = .open,
  }) async => const PagedList([]);

  @override
  Future<void> dismissReports(ContentReportTarget target, String targetId) async {}

  @override
  Future<void> removeReview(String reviewId, ContentReportReason reason) async {}

  @override
  Future<void> removeReviewPhoto(String reviewId, String url, ContentReportReason reason) async {}
  @override
  Future<void> removeReviewReply(String reviewId, ContentReportReason reason) async {}

  @override
  Future<void> removeChatMessage(String messageId, ContentReportReason reason) async {}

  @override
  Future<void> removeShopNews(String newsId, ContentReportReason reason) async {}

  @override
  Future<PagedList<FlashSaleModel>> flashSales({
    int page = 1,
    AdminFlashSaleFilter filter = .all,
  }) async => const PagedList([]);

  @override
  Future<void> cancelFlashSale(String saleId) async {}
}
