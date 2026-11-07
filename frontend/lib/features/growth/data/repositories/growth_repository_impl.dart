import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/domain/repositories/growth_repository.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

class GrowthRepositoryImpl implements GrowthRepository {
  GrowthRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<ProductModel>> wishlist() => _productList('/wishlist');

  @override
  Future<bool> isWishlisted(String productId) async {
    final response = await _dio.get<dynamic>('/wishlist/$productId');
    final data = apiPayload<Map<String, dynamic>>(response);
    return data['wishlisted'] as bool? ?? false;
  }

  @override
  Future<void> addWishlist(String productId) => _dio.put<dynamic>('/wishlist/$productId');

  @override
  Future<void> removeWishlist(String productId) => _dio.delete<dynamic>('/wishlist/$productId');

  @override
  Future<List<ProductModel>> recentlyViewed() => _productList('/recently-viewed');

  @override
  Future<void> recordView(String productId) => _dio.put<dynamic>('/recently-viewed/$productId');

  Future<List<ProductModel>> _productList(String path) async {
    final response = await _dio.get<dynamic>(path);
    final data = apiPayload<List<dynamic>?>(response) ?? const <dynamic>[];
    return data
        .map(
          (item) => ProductModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<ReviewPageModel> reviews(String productId, {int page = 1}) async {
    final response = await _dio.get<dynamic>(
      '/products/$productId/reviews',
      queryParameters: {'page': page, 'limit': 20},
    );
    return ReviewPageModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ReviewEligibilityModel> reviewEligibility(String productId) async {
    final response = await _dio.get<dynamic>(
      '/products/$productId/review-eligibility',
    );
    return ReviewEligibilityModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<void> submitReview(
    String productId,
    int rating,
    String title,
    String body,
  ) =>
      _dio.put<dynamic>(
        '/products/$productId/reviews',
        data: {'rating': rating, 'title': title, 'body': body},
      );

  @override
  Future<CouponQuoteModel> quoteCoupon(
    String code,
    List<CouponQuoteLineModel> lines,
  ) async {
    final response = await _dio.post<dynamic>(
      '/promotions/quote',
      data: {
        'code': code,
        'lines': lines.map((line) => line.toJson()).toList(growable: false),
      },
    );
    return CouponQuoteModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<CouponStackQuoteModel> quoteCouponStack(
    CouponSelectionModel selection,
    List<CouponQuoteLineModel> lines,
  ) async {
    final response = await _dio.post<dynamic>(
      '/promotions/stack-quote',
      data: {
        ...selection.toJson(),
        'lines': lines.map((line) => line.toJson()).toList(growable: false),
      },
    );
    return CouponStackQuoteModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<NotificationPageModel> notifications() async {
    final response = await _dio.get<dynamic>('/notifications');
    return NotificationPageModel.fromJson(
      apiPayload<Map<String, dynamic>>(response),
    );
  }

  @override
  Future<void> markNotificationRead(String id) => _dio.put<dynamic>('/notifications/$id/read');

  @override
  Future<void> markAllNotificationsRead() => _dio.put<dynamic>('/notifications/read-all');

  @override
  Future<List<SupportTicketModel>> supportTickets() async {
    final response = await _dio.get<dynamic>('/support/tickets');
    final data = apiPayload<List<dynamic>?>(response) ?? const <dynamic>[];
    return data
        .map(
          (item) => SupportTicketModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> createSupportTicket(
    String subject,
    String category,
    String message,
  ) =>
      _dio.post<dynamic>(
        '/support/tickets',
        data: {
          'subject': subject,
          'category': category,
          'message': message,
        },
      );

  @override
  Future<void> replySupportTicket(String id, String message) => _dio.post<dynamic>(
        '/support/tickets/$id/messages',
        data: {'message': message},
      );

  @override
  Future<List<RefundRequestModel>> refundRequests() async {
    final response = await _dio.get<dynamic>('/refund-requests');
    final data = apiPayload<List<dynamic>?>(response) ?? const <dynamic>[];
    return data
        .map(
          (item) => RefundRequestModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(growable: false);
  }

  @override
  Future<void> createRefundRequest(String orderId, String reason) => _dio.post<dynamic>(
        '/orders/$orderId/refund-requests',
        data: {'reason': reason},
      );
}
