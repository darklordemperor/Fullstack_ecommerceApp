// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'return_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(returnRepository)
final returnRepositoryProvider = ReturnRepositoryProvider._();

final class ReturnRepositoryProvider
    extends
        $FunctionalProvider<
          ReturnRepository,
          ReturnRepository,
          ReturnRepository
        >
    with $Provider<ReturnRepository> {
  ReturnRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'returnRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$returnRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReturnRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReturnRepository create(Ref ref) {
    return returnRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReturnRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReturnRepository>(value),
    );
  }
}

String _$returnRepositoryHash() => r'cf00597690eed5cb98ec14913ee40bd627c85a5f';

/// The customer's returns, newest first.

@ProviderFor(CustomerReturns)
final customerReturnsProvider = CustomerReturnsProvider._();

/// The customer's returns, newest first.
final class CustomerReturnsProvider
    extends
        $AsyncNotifierProvider<CustomerReturns, PagedList<ReturnRequestModel>> {
  /// The customer's returns, newest first.
  CustomerReturnsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'customerReturnsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$customerReturnsHash();

  @$internal
  @override
  CustomerReturns create() => CustomerReturns();
}

String _$customerReturnsHash() => r'f78e22c5206e7b20412c4e5b09c253f2c7cc500b';

/// The customer's returns, newest first.

abstract class _$CustomerReturns
    extends $AsyncNotifier<PagedList<ReturnRequestModel>> {
  FutureOr<PagedList<ReturnRequestModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<ReturnRequestModel>>,
              PagedList<ReturnRequestModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<ReturnRequestModel>>,
                PagedList<ReturnRequestModel>
              >,
              AsyncValue<PagedList<ReturnRequestModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The shop's returns: the open ones (oldest first) or every one.

@ProviderFor(SellerReturns)
final sellerReturnsProvider = SellerReturnsFamily._();

/// The shop's returns: the open ones (oldest first) or every one.
final class SellerReturnsProvider
    extends
        $AsyncNotifierProvider<SellerReturns, PagedList<ReturnRequestModel>> {
  /// The shop's returns: the open ones (oldest first) or every one.
  SellerReturnsProvider._({
    required SellerReturnsFamily super.from,
    required ReturnQueue super.argument,
  }) : super(
         retry: null,
         name: r'sellerReturnsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$sellerReturnsHash();

  @override
  String toString() {
    return r'sellerReturnsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  SellerReturns create() => SellerReturns();

  @override
  bool operator ==(Object other) {
    return other is SellerReturnsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$sellerReturnsHash() => r'0173e318a9dc3b28b3978e921467cbac9165a7e4';

/// The shop's returns: the open ones (oldest first) or every one.

final class SellerReturnsFamily extends $Family
    with
        $ClassFamilyOverride<
          SellerReturns,
          AsyncValue<PagedList<ReturnRequestModel>>,
          PagedList<ReturnRequestModel>,
          FutureOr<PagedList<ReturnRequestModel>>,
          ReturnQueue
        > {
  SellerReturnsFamily._()
    : super(
        retry: null,
        name: r'sellerReturnsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The shop's returns: the open ones (oldest first) or every one.

  SellerReturnsProvider call(ReturnQueue queue) =>
      SellerReturnsProvider._(argument: queue, from: this);

  @override
  String toString() => r'sellerReturnsProvider';
}

/// The shop's returns: the open ones (oldest first) or every one.

abstract class _$SellerReturns
    extends $AsyncNotifier<PagedList<ReturnRequestModel>> {
  late final _$args = ref.$arg as ReturnQueue;
  ReturnQueue get queue => _$args;

  FutureOr<PagedList<ReturnRequestModel>> build(ReturnQueue queue);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<ReturnRequestModel>>,
              PagedList<ReturnRequestModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<ReturnRequestModel>>,
                PagedList<ReturnRequestModel>
              >,
              AsyncValue<PagedList<ReturnRequestModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Runs return steps one at a time and refreshes both lists after each.

@ProviderFor(ReturnActions)
final returnActionsProvider = ReturnActionsProvider._();

/// Runs return steps one at a time and refreshes both lists after each.
final class ReturnActionsProvider
    extends $NotifierProvider<ReturnActions, ReturnActionState> {
  /// Runs return steps one at a time and refreshes both lists after each.
  ReturnActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'returnActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$returnActionsHash();

  @$internal
  @override
  ReturnActions create() => ReturnActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReturnActionState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReturnActionState>(value),
    );
  }
}

String _$returnActionsHash() => r'5ee1c83430cea4cf9eab35aaeaeed65682b6fea4';

/// Runs return steps one at a time and refreshes both lists after each.

abstract class _$ReturnActions extends $Notifier<ReturnActionState> {
  ReturnActionState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ReturnActionState, ReturnActionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ReturnActionState, ReturnActionState>,
              ReturnActionState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
