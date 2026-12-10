// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payout_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(payoutRepository)
final payoutRepositoryProvider = PayoutRepositoryProvider._();

final class PayoutRepositoryProvider
    extends
        $FunctionalProvider<
          PayoutRepository,
          PayoutRepository,
          PayoutRepository
        >
    with $Provider<PayoutRepository> {
  PayoutRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'payoutRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$payoutRepositoryHash();

  @$internal
  @override
  $ProviderElement<PayoutRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PayoutRepository create(Ref ref) {
    return payoutRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PayoutRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PayoutRepository>(value),
    );
  }
}

String _$payoutRepositoryHash() => r'95a29ccc3c0ee203a9dbddf88cc0056ef252bc85';

@ProviderFor(payoutSummary)
final payoutSummaryProvider = PayoutSummaryProvider._();

final class PayoutSummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<PayoutSummaryModel>,
          PayoutSummaryModel,
          FutureOr<PayoutSummaryModel>
        >
    with
        $FutureModifier<PayoutSummaryModel>,
        $FutureProvider<PayoutSummaryModel> {
  PayoutSummaryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'payoutSummaryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$payoutSummaryHash();

  @$internal
  @override
  $FutureProviderElement<PayoutSummaryModel> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PayoutSummaryModel> create(Ref ref) {
    return payoutSummary(ref);
  }
}

String _$payoutSummaryHash() => r'90d7ebd275bd00e8c106a58655e60ffa269dbf53';

/// Null until the seller adds an account.

@ProviderFor(payoutAccount)
final payoutAccountProvider = PayoutAccountProvider._();

/// Null until the seller adds an account.

final class PayoutAccountProvider
    extends
        $FunctionalProvider<
          AsyncValue<PayoutAccountModel?>,
          PayoutAccountModel?,
          FutureOr<PayoutAccountModel?>
        >
    with
        $FutureModifier<PayoutAccountModel?>,
        $FutureProvider<PayoutAccountModel?> {
  /// Null until the seller adds an account.
  PayoutAccountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'payoutAccountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$payoutAccountHash();

  @$internal
  @override
  $FutureProviderElement<PayoutAccountModel?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PayoutAccountModel?> create(Ref ref) {
    return payoutAccount(ref);
  }
}

String _$payoutAccountHash() => r'a16023e15137548eed3645c5c48f31f4f8b94d55';

/// The seller's ledger, a page at a time, newest first.

@ProviderFor(SellerLedger)
final sellerLedgerProvider = SellerLedgerProvider._();

/// The seller's ledger, a page at a time, newest first.
final class SellerLedgerProvider
    extends $AsyncNotifierProvider<SellerLedger, PagedList<LedgerEntryModel>> {
  /// The seller's ledger, a page at a time, newest first.
  SellerLedgerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sellerLedgerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sellerLedgerHash();

  @$internal
  @override
  SellerLedger create() => SellerLedger();
}

String _$sellerLedgerHash() => r'0e5c9d8bacb465d3268fc893990e5c4b0cdff10b';

/// The seller's ledger, a page at a time, newest first.

abstract class _$SellerLedger
    extends $AsyncNotifier<PagedList<LedgerEntryModel>> {
  FutureOr<PagedList<LedgerEntryModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<LedgerEntryModel>>,
              PagedList<LedgerEntryModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<LedgerEntryModel>>,
                PagedList<LedgerEntryModel>
              >,
              AsyncValue<PagedList<LedgerEntryModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(PayoutAccountEditor)
final payoutAccountEditorProvider = PayoutAccountEditorProvider._();

final class PayoutAccountEditorProvider
    extends $NotifierProvider<PayoutAccountEditor, PayoutAccountEditorState> {
  PayoutAccountEditorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'payoutAccountEditorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$payoutAccountEditorHash();

  @$internal
  @override
  PayoutAccountEditor create() => PayoutAccountEditor();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PayoutAccountEditorState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PayoutAccountEditorState>(value),
    );
  }
}

String _$payoutAccountEditorHash() =>
    r'32ab966c9df446eae84f0b2bb8068aa44240e225';

abstract class _$PayoutAccountEditor
    extends $Notifier<PayoutAccountEditorState> {
  PayoutAccountEditorState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<PayoutAccountEditorState, PayoutAccountEditorState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PayoutAccountEditorState, PayoutAccountEditorState>,
              PayoutAccountEditorState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
