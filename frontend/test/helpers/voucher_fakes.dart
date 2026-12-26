import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/voucher/domain/entities/wallet_voucher.dart';
import 'package:ecommerce_frontend/features/voucher/domain/repositories/voucher_repository.dart';

/// A "20% off" voucher of the Mug shop whose id is its [code].
WalletVoucher walletVoucher(
  String code, {
  Duration left = const Duration(days: 20),
  String state = 'ready',
  bool reward = false,
}) => .fromJson({
  'id': code,
  'code': code,
  'description': 'Everything in the shop',
  'discount_type': 'percent',
  'discount_value': 20,
  'min_spend_satang': 50000,
  'ends_at': DateTime.now().add(left).toIso8601String(),
  'seller_id': 'shop',
  'shop_name': 'Mug shop',
  'reward': reward,
  'state': state,
});

class FakeVoucherRepository implements VoucherRepository {
  FakeVoucherRepository({this.vouchers = const [], this.suggested});

  List<WalletVoucher> vouchers;
  final VoucherSuggestion? suggested;

  /// Why the next save fails.
  Exception? failure;

  @override
  Future<List<WalletVoucher>> wallet() async => vouchers;

  @override
  Future<void> save(String voucherId) async {
    if (failure case final error?) throw error;
    vouchers = [...vouchers, walletVoucher(voucherId)];
  }

  @override
  Future<void> remove(String voucherId) async =>
      vouchers = [...vouchers.where((item) => item.voucher.id != voucherId)];

  @override
  Future<VoucherSuggestion?> suggestion(List<CouponQuoteLineModel> lines) async => suggested;
}
