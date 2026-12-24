import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/stock_alert_repository.dart';

/// Dio-backed implementation of [StockAlertRepository].
class StockAlertRepositoryImpl implements StockAlertRepository {
  StockAlertRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<Map<String, int>> limits() async {
    final response = await _dio.get<Object?>('/seller/stock-alerts');
    return {
      for (final alert in apiPayload<List<dynamic>>(response).cast<Map<String, dynamic>>())
        alert['product_id'] as String: (alert['threshold'] as num).toInt(),
    };
  }

  @override
  Future<void> watch(String productId, int limit) =>
      _dio.put<Object?>('/seller/products/$productId/stock-alert', data: {'threshold': limit});

  @override
  Future<void> stopWatching(String productId) =>
      _dio.delete<Object?>('/seller/products/$productId/stock-alert');
}
