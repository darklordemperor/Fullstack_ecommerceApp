import 'package:ecommerce_frontend/features/seller/domain/repositories/stock_alert_repository.dart';

class FakeStockAlertRepository implements StockAlertRepository {
  FakeStockAlertRepository([Map<String, int>? limits]) : saved = {...?limits};

  final Map<String, int> saved;
  Exception? failure;

  @override
  Future<Map<String, int>> limits() async => {...saved};

  @override
  Future<void> watch(String productId, int limit) async {
    if (failure case final error?) throw error;
    saved[productId] = limit;
  }

  @override
  Future<void> stopWatching(String productId) async {
    if (failure case final error?) throw error;
    saved.remove(productId);
  }
}
