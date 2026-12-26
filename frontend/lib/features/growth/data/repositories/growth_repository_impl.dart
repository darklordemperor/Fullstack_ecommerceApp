import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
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
    final response = await _dio.get<Object?>('/wishlist/$productId');
    final data = apiPayload<Map<String, dynamic>>(response);
    return data['wishlisted'] as bool? ?? false;
  }

  @override
  Future<void> addWishlist(String productId) => _dio.put<Object?>('/wishlist/$productId');

  @override
  Future<void> removeWishlist(String productId) => _dio.delete<Object?>('/wishlist/$productId');

  @override
  Future<bool> isWaitingForRestock(String productId) async {
    final response = await _dio.get<Object?>('/products/$productId/restock-alert');
    final data = apiPayload<Map<String, dynamic>>(response);
    return data['subscribed'] as bool? ?? false;
  }

  @override
  Future<void> subscribeRestockAlert(String productId) =>
      _dio.put<Object?>('/products/$productId/restock-alert');

  @override
  Future<void> unsubscribeRestockAlert(String productId) =>
      _dio.delete<Object?>('/products/$productId/restock-alert');

  @override
  Future<List<ProductModel>> recentlyViewed() => _productList('/recently-viewed');

  @override
  Future<void> recordView(String productId) => _dio.put<Object?>('/recently-viewed/$productId');

  Future<List<ProductModel>> _productList(String path) async {
    final response = await _dio.get<Object?>(path, queryParameters: ApiPaths.cards);
    final data = apiPayload<List<dynamic>?>(response) ?? const <dynamic>[];
    return data.map((item) => ProductModel.fromJson(.from(item as Map))).toList(growable: false);
  }

  @override
  Future<ReviewPageModel> reviews(
    String productId, {
    int page = 1,
    ReviewOrder order = .newest,
    ReviewFilter filter = const ReviewFilter(),
  }) async {
    final response = await _dio.get<Object?>(
      '/products/$productId/reviews',
      queryParameters: {
        'page': page,
        'limit': 20,
        'sort': order.name,
        'rating': ?filter.stars,
        if (filter.photosOnly) 'photos': true,
      },
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<ReviewEligibilityModel> reviewEligibility(String productId) async {
    final response = await _dio.get<Object?>('/products/$productId/review-eligibility');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> submitReview(
    String productId,
    int rating,
    String title,
    String body, {
    List<String> photos = const [],
  }) => _dio.put<Object?>(
    '/products/$productId/reviews',
    data: {'rating': rating, 'title': title, 'body': body, 'photos': photos},
  );

  @override
  Future<CouponQuoteModel> quoteCoupon(String code, List<CouponQuoteLineModel> lines) async {
    final response = await _dio.post<Object?>(
      '/promotions/quote',
      data: {'code': code, 'lines': lines.map((line) => line.toJson()).toList(growable: false)},
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<CouponStackQuoteModel> quoteCouponStack(
    CouponSelectionModel selection,
    List<CouponQuoteLineModel> lines,
  ) async {
    final response = await _dio.post<Object?>(
      '/promotions/stack-quote',
      data: {
        ...selection.toJson(),
        'lines': lines.map((line) => line.toJson()).toList(growable: false),
      },
    );
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<NotificationPageModel> notifications() async {
    final response = await _dio.get<Object?>('/notifications');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<void> markNotificationRead(String id) => _dio.put<Object?>('/notifications/$id/read');

  @override
  Future<void> markAllNotificationsRead() => _dio.put<Object?>('/notifications/read-all');

  @override
  Future<PagedList<SupportTicketModel>> supportTickets({int page = 1}) async {
    final response = await _dio.get<Object?>(
      '/support/tickets',
      queryParameters: listPageQuery(page),
    );
    return apiPagedList(response, SupportTicketModel.fromJson);
  }

  @override
  Future<void> createSupportTicket(String subject, String category, String message) =>
      _dio.post<Object?>(
        '/support/tickets',
        data: {'subject': subject, 'category': category, 'message': message},
      );

  @override
  Future<void> replySupportTicket(String id, String message) =>
      _dio.post<Object?>('/support/tickets/$id/messages', data: {'message': message});

  @override
  Future<void> sendSupportPhoto(String id, Uint8List bytes, String fileName) => _dio.post<Object?>(
    '/support/tickets/$id/photos',
    data: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: fileName)}),
  );

  @override
  Future<PagedList<RefundRequestModel>> refundRequests({int page = 1}) async {
    final response = await _dio.get<Object?>(
      '/refund-requests',
      queryParameters: listPageQuery(page),
    );
    return apiPagedList(response, RefundRequestModel.fromJson);
  }

  @override
  Future<void> createRefundRequest(String orderId, String reason) =>
      _dio.post<Object?>('/orders/$orderId/refund-requests', data: {'reason': reason});
}
