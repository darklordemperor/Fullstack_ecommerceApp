/// What the marketplace owes the seller, in satang.
class PayoutSummaryModel {
  const PayoutSummaryModel({
    required this.pendingSatang,
    required this.availableSatang,
    required this.paidOutSatang,
    required this.commissionBps,
    required this.holdDays,
  });

  final int pendingSatang;

  /// Negative when a refund reversed a sale that was already paid out.
  final int availableSatang;
  final int paidOutSatang;
  final int commissionBps;
  final int holdDays;

  factory PayoutSummaryModel.fromJson(Map<String, dynamic> json) => PayoutSummaryModel(
        pendingSatang: (json['pending_satang'] as num? ?? 0).toInt(),
        availableSatang: (json['available_satang'] as num? ?? 0).toInt(),
        paidOutSatang: (json['paid_out_satang'] as num? ?? 0).toInt(),
        commissionBps: (json['commission_bps'] as num? ?? 0).toInt(),
        holdDays: (json['hold_days'] as num? ?? 0).toInt(),
      );
}

/// One sale, refund reversal or payout in the seller's ledger.
class LedgerEntryModel {
  const LedgerEntryModel({
    required this.id,
    required this.kind,
    required this.orderId,
    required this.reference,
    required this.itemsSatang,
    required this.commissionSatang,
    required this.shippingSatang,
    required this.netSatang,
    required this.availableAt,
  });

  final String id;

  /// sale, refund_reversal or payout.
  final String kind;
  final String? orderId;
  final String? reference;
  final int itemsSatang;
  final int commissionSatang;
  final int shippingSatang;
  final int netSatang;
  final DateTime availableAt;

  bool get isSale => kind == 'sale';

  factory LedgerEntryModel.fromJson(Map<String, dynamic> json) => LedgerEntryModel(
        id: json['id'] as String? ?? '',
        kind: json['kind'] as String? ?? 'sale',
        orderId: switch (json['order_id']) {
          final String id when id.isNotEmpty => id,
          _ => null,
        },
        reference: switch (json['reference']) {
          final String value when value.isNotEmpty => value,
          _ => null,
        },
        itemsSatang: (json['items_satang'] as num? ?? 0).toInt(),
        commissionSatang: (json['commission_satang'] as num? ?? 0).toInt(),
        shippingSatang: (json['shipping_satang'] as num? ?? 0).toInt(),
        netSatang: (json['net_satang'] as num? ?? 0).toInt(),
        availableAt: DateTime.tryParse(json['available_at'] as String? ?? '') ?? DateTime.utc(1970),
      );
}

/// The seller's payout account as the seller sees it: number masked.
class PayoutAccountModel {
  const PayoutAccountModel({
    required this.bankName,
    required this.accountName,
    required this.accountNumberMasked,
  });

  final String bankName;
  final String accountName;
  final String accountNumberMasked;

  factory PayoutAccountModel.fromJson(Map<String, dynamic> json) => PayoutAccountModel(
        bankName: json['bank_name'] as String? ?? '',
        accountName: json['account_name'] as String? ?? '',
        accountNumberMasked: json['account_number_masked'] as String? ?? '',
      );
}

/// What the seller enters to add or change the account.
class PayoutAccountDraft {
  const PayoutAccountDraft({
    required this.bankName,
    required this.accountName,
    required this.accountNumber,
  });

  final String bankName;
  final String accountName;
  final String accountNumber;

  Map<String, dynamic> toJson() => {
        'bank_name': bankName.trim(),
        'account_name': accountName.trim(),
        'account_number': accountNumber.trim(),
      };
}
