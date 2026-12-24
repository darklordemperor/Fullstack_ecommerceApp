import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/stock_alert_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/stock_alert_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'stock_alert_provider.g.dart';

@riverpod
StockAlertRepository stockAlertRepository(Ref ref) =>
    StockAlertRepositoryImpl(ref.watch(dioProvider));

/// The seller's low-stock limits, by product id.
@riverpod
class StockAlerts extends _$StockAlerts {
  @override
  Future<Map<String, int>> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(stockAlertRepositoryProvider).limits();
  }

  /// Sets the limit, or removes it when [limit] is null. Returns why it
  /// failed; null when it was saved.
  Future<Object?> save(String productId, int? limit) async {
    final repository = ref.read(stockAlertRepositoryProvider);
    try {
      await (limit == null
          ? repository.stopWatching(productId)
          : repository.watch(productId, limit));
    } catch (error) {
      return error;
    }
    if (ref.mounted) {
      state = AsyncData(
        {...?state.value, productId: ?limit}
          ..removeWhere((id, _) => limit == null && id == productId),
      );
    }
    return null;
  }
}
