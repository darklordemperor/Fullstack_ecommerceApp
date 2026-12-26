import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/entities/flash_sale_model.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/repositories/flash_sale_repository.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';

class FlashSaleRepositoryImpl implements FlashSaleRepository {
  FlashSaleRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<ProductModel>> activeProducts({int limit = 20}) async {
    final response = await _dio.get<Object?>(
      '/flash-sales',
      queryParameters: {'limit': limit, ...ApiPaths.cards},
    );
    return apiPayload<List<dynamic>>(response)
        .map((item) => ProductModel.fromJson(.from(item as Map)))
        .toList(growable: false);
  }

  @override
  Future<PagedList<FlashSaleModel>> sellerSales({int page = 1}) async {
    final response = await _dio.get<Object?>(
      '/seller/flash-sales',
      queryParameters: listPageQuery(page),
    );
    return apiPagedList(response, FlashSaleModel.fromJson);
  }

  @override
  Future<FlashSaleModel> create(FlashSaleDraft draft) async {
    final response = await _dio.post<Object?>('/seller/flash-sales', data: draft.toJson());
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<FlashSaleModel> cancel(String saleId) async {
    final response = await _dio.post<Object?>('/seller/flash-sales/$saleId/cancel');
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
