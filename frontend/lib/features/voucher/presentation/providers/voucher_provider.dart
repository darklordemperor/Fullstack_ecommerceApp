import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/shipping_quote.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/voucher/data/repositories/voucher_repository_impl.dart';
import 'package:ecommerce_frontend/features/voucher/domain/entities/wallet_voucher.dart';
import 'package:ecommerce_frontend/features/voucher/domain/repositories/voucher_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'voucher_provider.g.dart';

@riverpod
VoucherRepository voucherRepository(Ref ref) => VoucherRepositoryImpl(ref.watch(dioProvider));

/// The signed-in customer's saved vouchers.
@riverpod
class VoucherWallet extends _$VoucherWallet {
  @override
  Future<List<WalletVoucher>> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(voucherRepositoryProvider).wallet();
  }

  /// Saves the voucher, or takes it out. Returns why it failed; null when it
  /// worked.
  Future<Object?> setSaved(String voucherId, {required bool saved}) async {
    final repository = ref.read(voucherRepositoryProvider);
    try {
      await (saved ? repository.save(voucherId) : repository.remove(voucherId));
      if (!ref.mounted) return null;
      final wallet = await repository.wallet();
      if (ref.mounted) state = AsyncData(wallet);
      return null;
    } catch (error) {
      return error;
    }
  }
}

/// The saved voucher that takes the most off the lines encoded in [linesKey]
/// (see [shippingQuoteKey]), if any.
@riverpod
Future<VoucherSuggestion?> voucherSuggestion(Ref ref, String linesKey) async {
  ref.watch(sessionEpochProvider);
  final lines = shippingQuoteLines(linesKey);
  if (lines.isEmpty) return null;
  return ref.watch(voucherRepositoryProvider).suggestion([
    for (final line in lines)
      CouponQuoteLineModel(
        productId: line.productId,
        variantId: line.variantId,
        quantity: line.quantity,
      ),
  ]);
}
