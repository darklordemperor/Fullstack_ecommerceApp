import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_moderation_filters.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/reported_content.dart';
import 'package:ecommerce_frontend/features/admin/domain/repositories/admin_repository.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/entities/flash_sale_model.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/content_report.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_question_model.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';

/// Dio-backed implementation of [AdminRepository].
class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<Map<String, dynamic>> stats() async {
    final response = await _dio.get<Object?>('/admin/stats');
    return apiPayload<Map<String, dynamic>>(response);
  }

  @override
  Future<PagedList<UserModel>> users({
    int page = 1,
    String search = '',
    AdminUserStatus status = .all,
  }) async {
    final response = await _dio.get<Object?>(
      '/admin/users',
      queryParameters: {
        ...listPageQuery(page, search: search),
        if (status != .all) 'status': status.apiValue,
      },
    );
    return apiPagedList(response, UserModel.fromJson);
  }

  @override
  Future<PagedList<ProductModel>> products({int page = 1, String search = ''}) async {
    final response = await _dio.get<Object?>(
      '/admin/products',
      queryParameters: listPageQuery(page, search: search),
    );
    return apiPagedList(response, ProductModel.fromJson);
  }

  @override
  Future<PagedList<OrderModel>> orders({int page = 1, String search = ''}) async {
    final response = await _dio.get<Object?>(
      '/admin/orders',
      queryParameters: {
        ...listPageQuery(page, search: search),
        ...ApiPaths.cards,
      },
    );
    return apiPagedList(response, OrderModel.fromJson);
  }

  @override
  Future<void> setBanned(String userId, {required bool banned}) async {
    await _dio.put<Object?>('/admin/users/$userId/ban', data: {'banned': banned});
  }

  @override
  Future<void> approveSeller(String userId) async {
    await _dio.put<Object?>('/admin/seller-applications/$userId/approve');
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await _dio.delete<Object?>('/admin/products/$productId');
  }

  @override
  Future<PagedList<SupportTicketModel>> supportTickets({
    int page = 1,
    AdminTicketFilter filter = .all,
  }) async {
    final response = await _dio.get<Object?>(
      '/admin/support/tickets',
      queryParameters: {...listPageQuery(page), if (filter != .all) 'status': filter.apiValue},
    );
    return apiNestedPagedList(response, SupportTicketModel.fromJson);
  }

  @override
  Future<void> replyTicket(String ticketId, String message) async {
    await _dio.post<Object?>(
      '/admin/support/tickets/$ticketId/messages',
      data: {'message': message},
    );
  }

  @override
  Future<void> updateTicket(
    String ticketId, {
    required String status,
    required String priority,
  }) async {
    await _dio.put<Object?>(
      '/admin/support/tickets/$ticketId/status',
      data: {'status': status, 'priority': priority},
    );
  }

  @override
  Future<PagedList<RefundRequestModel>> refundRequests({
    int page = 1,
    AdminRefundFilter filter = .all,
  }) async {
    final response = await _dio.get<Object?>(
      '/admin/refund-requests',
      queryParameters: {...listPageQuery(page), if (filter != .all) 'status': filter.apiValue},
    );
    return apiNestedPagedList(response, RefundRequestModel.fromJson);
  }

  @override
  Future<void> resolveRefund(String refundId, AdminRefundDecision decision, String note) async {
    await _dio.put<Object?>(
      '/admin/refund-requests/$refundId',
      data: {'status': decision.apiValue, 'resolution': note.trim()},
    );
  }

  @override
  Future<void> recheckRefund(String refundId) async {
    await _dio.post<Object?>('/admin/refund-requests/$refundId/reconcile');
  }

  @override
  Future<PagedList<ProductQuestionModel>> questions({int page = 1, String search = ''}) async {
    final response = await _dio.get<Object?>(
      '/admin/questions',
      queryParameters: listPageQuery(page, search: search),
    );
    return apiPagedList(response, ProductQuestionModel.fromJson);
  }

  @override
  Future<void> removeQuestion(String questionId, {ContentReportReason reason = .other}) async {
    await _dio.delete<Object?>(
      '/admin/questions/$questionId',
      queryParameters: {'reason': reason.apiValue},
    );
  }

  @override
  Future<PagedList<ReturnRequestModel>> returns({
    int page = 1,
    AdminReturnFilter filter = .open,
  }) async {
    final response = await _dio.get<Object?>(
      '/admin/returns',
      queryParameters: {...listPageQuery(page), 'status': filter.apiValue},
    );
    return apiPagedList(response, ReturnRequestModel.fromJson);
  }

  @override
  Future<PagedList<ReportedContentModel>> reports({
    int page = 1,
    AdminReportFilter filter = .open,
  }) async {
    final response = await _dio.get<Object?>(
      '/admin/reports',
      queryParameters: {...listPageQuery(page), 'status': filter.apiValue},
    );
    return apiPagedList(response, ReportedContentModel.fromJson);
  }

  @override
  Future<void> dismissReports(ContentReportTarget target, String targetId) async {
    await _dio.post<Object?>('/admin/reports/${target.apiValue}/$targetId/dismiss');
  }

  @override
  Future<void> removeReview(String reviewId, ContentReportReason reason) async {
    await _dio.delete<Object?>(
      '/admin/reviews/$reviewId',
      queryParameters: {'reason': reason.apiValue},
    );
  }

  @override
  Future<void> removeReviewPhoto(String reviewId, String url, ContentReportReason reason) async {
    await _dio.delete<Object?>(
      '/admin/reviews/$reviewId/photos',
      queryParameters: {'url': url, 'reason': reason.apiValue},
    );
  }

  @override
  Future<void> removeReviewReply(String reviewId, ContentReportReason reason) async {
    await _dio.delete<Object?>(
      '/admin/reviews/$reviewId/reply',
      queryParameters: {'reason': reason.apiValue},
    );
  }

  @override
  Future<void> removeShopNews(String newsId, ContentReportReason reason) async {
    await _dio.delete<Object?>(
      '/admin/shop-news/$newsId',
      queryParameters: {'reason': reason.apiValue},
    );
  }

  @override
  Future<void> removeChatMessage(String messageId, ContentReportReason reason) async {
    await _dio.delete<Object?>(
      '/admin/chat-messages/$messageId',
      queryParameters: {'reason': reason.apiValue},
    );
  }

  @override
  Future<PagedList<FlashSaleModel>> flashSales({
    int page = 1,
    AdminFlashSaleFilter filter = .all,
  }) async {
    final response = await _dio.get<Object?>(
      '/admin/flash-sales',
      queryParameters: {...listPageQuery(page), 'status': filter.apiValue},
    );
    return apiPagedList(response, FlashSaleModel.fromJson);
  }

  @override
  Future<void> cancelFlashSale(String saleId) async {
    await _dio.post<Object?>('/admin/flash-sales/$saleId/cancel');
  }
}
