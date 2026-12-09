import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/payout/domain/entities/payout_models.dart';

abstract interface class PayoutRepository {
  Future<PayoutSummaryModel> summary();

  /// One page (1-based) of the seller's ledger, newest first.
  Future<PagedList<LedgerEntryModel>> ledger({int page = 1});

  /// Null until the seller adds an account.
  Future<PayoutAccountModel?> account();
  Future<PayoutAccountModel> saveAccount(PayoutAccountDraft draft);
}
