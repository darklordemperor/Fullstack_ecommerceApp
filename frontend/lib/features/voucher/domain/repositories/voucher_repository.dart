import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/voucher/domain/entities/wallet_voucher.dart';

/// The customer's saved shop vouchers.
abstract interface class VoucherRepository {
  /// Usable ones first, the one that ends first on top.
  Future<List<WalletVoucher>> wallet();
  Future<void> save(String voucherId);
  Future<void> remove(String voucherId);

  /// Null when no saved voucher fits the products.
  Future<VoucherSuggestion?> suggestion(List<CouponQuoteLineModel> lines);
}
