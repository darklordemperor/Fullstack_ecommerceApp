import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';

/// What a voucher in the wallet can be used for right now.
enum WalletVoucherState {
  ready,

  /// Its time has not started yet.
  upcoming,
  used,

  /// The shop withdrew it, or other customers used it up.
  gone,
  expired,
}

/// A shop voucher the customer saved, or got for following the shop.
class WalletVoucher {
  const WalletVoucher({
    required this.voucher,
    required this.sellerId,
    required this.shopName,
    required this.reward,
    required this.state,
  });

  factory WalletVoucher.fromJson(Map<String, dynamic> json) => WalletVoucher(
    voucher: .fromJson(json),
    sellerId: json['seller_id'] as String? ?? '',
    shopName: json['shop_name'] as String? ?? '',
    reward: json['reward'] as bool? ?? false,
    state: WalletVoucherState.values.asNameMap()[json['state']] ?? .gone,
  );

  static const _soon = Duration(days: 3);

  final ShopVoucherModel voucher;
  final String sellerId;
  final String shopName;

  /// Came with following the shop; it cannot be taken out.
  final bool reward;
  final WalletVoucherState state;

  /// Whether it can still be used, but only for the next three days.
  bool endsSoon(DateTime now) =>
      state == .ready && (voucher.endsAt?.isBefore(now.add(_soon)) ?? false);
}

/// The voucher in the wallet that takes the most off a checkout.
class VoucherSuggestion {
  const VoucherSuggestion({required this.voucher, required this.discountSatang});

  factory VoucherSuggestion.fromJson(Map<String, dynamic> json) => VoucherSuggestion(
    voucher: .fromJson(.from(json['voucher'] as Map)),
    discountSatang: (json['discount_satang'] as num? ?? 0).toInt(),
  );

  final WalletVoucher voucher;
  final int discountSatang;
}
