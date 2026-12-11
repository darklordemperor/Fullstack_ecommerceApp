import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/paging/paged_list_notifier.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/payout/data/repositories/payout_repository_impl.dart';
import 'package:ecommerce_frontend/features/payout/domain/entities/payout_models.dart';
import 'package:ecommerce_frontend/features/payout/domain/repositories/payout_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'payout_provider.g.dart';

@Riverpod(keepAlive: true)
PayoutRepository payoutRepository(Ref ref) => PayoutRepositoryImpl(ref.read(dioProvider));

@riverpod
Future<PayoutSummaryModel> payoutSummary(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(payoutRepositoryProvider).summary();
}

/// Null until the seller adds an account.
@riverpod
Future<PayoutAccountModel?> payoutAccount(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(payoutRepositoryProvider).account();
}

/// The seller's ledger, a page at a time, newest first.
@riverpod
class SellerLedger extends _$SellerLedger with PagedListNotifierMixin<LedgerEntryModel> {
  @override
  Future<PagedList<LedgerEntryModel>> build() {
    ref
      ..watch(sessionEpochProvider)
      ..watch(payoutRepositoryProvider);
    return firstPage();
  }

  @override
  Future<PagedList<LedgerEntryModel>> fetchPage(int page) =>
      ref.read(payoutRepositoryProvider).ledger(page: page);

  @override
  Object keyOf(LedgerEntryModel item) => item.id;
}

/// The running account save and the serials the tab listens to.
class PayoutAccountEditorState {
  const PayoutAccountEditorState({
    this.saving = false,
    this.savedSerial = 0,
    this.errorSerial = 0,
    this.error,
  });

  final bool saving;
  final int savedSerial;
  final int errorSerial;
  final Object? error;
}

@Riverpod(keepAlive: true)
class PayoutAccountEditor extends _$PayoutAccountEditor {
  @override
  PayoutAccountEditorState build() {
    ref.watch(sessionEpochProvider);
    return const PayoutAccountEditorState();
  }

  Future<void> save(PayoutAccountDraft draft) async {
    if (state.saving) return;
    state = PayoutAccountEditorState(
      saving: true,
      savedSerial: state.savedSerial,
      errorSerial: state.errorSerial,
    );
    try {
      await ref.read(payoutRepositoryProvider).saveAccount(draft);
      if (!ref.mounted) return;
      ref.invalidate(payoutAccountProvider);
      state = PayoutAccountEditorState(
        savedSerial: state.savedSerial + 1,
        errorSerial: state.errorSerial,
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = PayoutAccountEditorState(
        savedSerial: state.savedSerial,
        errorSerial: state.errorSerial + 1,
        error: error,
      );
    }
  }
}

/// Reloads the totals, ledger and account (pull to refresh).
abstract final class PayoutRefresh {
  static void all(void Function(ProviderOrFamily provider) invalidate) {
    invalidate(payoutSummaryProvider);
    invalidate(sellerLedgerProvider);
    invalidate(payoutAccountProvider);
  }
}
