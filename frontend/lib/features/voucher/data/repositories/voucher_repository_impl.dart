import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/voucher/domain/entities/wallet_voucher.dart';
import 'package:ecommerce_frontend/features/voucher/domain/repositories/voucher_repository.dart';

/// Dio-backed implementation of [VoucherRepository].
class VoucherRepositoryImpl implements VoucherRepository {
  VoucherRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<WalletVoucher>> wallet() async {
    final response = await _dio.get<Object?>(ApiPaths.savedVouchers);
    return [for (final item in apiPayload<List<dynamic>>(response)) .fromJson(.from(item as Map))];
  }

  @override
  Future<void> save(String voucherId) => _dio.put<void>('${ApiPaths.savedVouchers}/$voucherId');

  @override
  Future<void> remove(String voucherId) =>
      _dio.delete<void>('${ApiPaths.savedVouchers}/$voucherId');

  @override
  Future<VoucherSuggestion?> suggestion(List<CouponQuoteLineModel> lines) async {
    final response = await _dio.post<Object?>(
      '/promotions/suggestion',
      data: {
        'lines': [for (final line in lines) line.toJson()],
      },
    );
    return switch (response.data) {
      {'data': final Map<dynamic, dynamic> data} => .fromJson(.from(data)),
      _ => null,
    };
  }
}
