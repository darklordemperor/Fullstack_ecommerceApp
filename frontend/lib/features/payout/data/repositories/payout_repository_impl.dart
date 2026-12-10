import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/payout/domain/entities/payout_models.dart';
import 'package:ecommerce_frontend/features/payout/domain/repositories/payout_repository.dart';

class PayoutRepositoryImpl implements PayoutRepository {
  PayoutRepositoryImpl(this._dio);

  final Dio _dio;

  @override
  Future<PayoutSummaryModel> summary() async {
    final response = await _dio.get<Object?>('/seller/payouts/summary');
    return PayoutSummaryModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }

  @override
  Future<PagedList<LedgerEntryModel>> ledger({int page = 1}) async {
    final response = await _dio.get<Object?>(
      '/seller/payouts/ledger',
      queryParameters: listPageQuery(page),
    );
    return apiPagedList(response, LedgerEntryModel.fromJson);
  }

  @override
  Future<PayoutAccountModel?> account() async {
    final response = await _dio.get<Object?>('/seller/payout-account');
    return switch (apiPayload<Object?>(response)) {
      final Map<dynamic, dynamic> json => PayoutAccountModel.fromJson(
        Map<String, dynamic>.from(json),
      ),
      _ => null,
    };
  }

  @override
  Future<PayoutAccountModel> saveAccount(PayoutAccountDraft draft) async {
    final response = await _dio.put<Object?>('/seller/payout-account', data: draft.toJson());
    return PayoutAccountModel.fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}
