// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voucher_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(voucherRepository)
final voucherRepositoryProvider = VoucherRepositoryProvider._();

final class VoucherRepositoryProvider
    extends
        $FunctionalProvider<
          VoucherRepository,
          VoucherRepository,
          VoucherRepository
        >
    with $Provider<VoucherRepository> {
  VoucherRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voucherRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voucherRepositoryHash();

  @$internal
  @override
  $ProviderElement<VoucherRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VoucherRepository create(Ref ref) {
    return voucherRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VoucherRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VoucherRepository>(value),
    );
  }
}

String _$voucherRepositoryHash() => r'e751218c84abfb101f4e63533cf68ee1facfe2db';

/// The signed-in customer's saved vouchers.

@ProviderFor(VoucherWallet)
final voucherWalletProvider = VoucherWalletProvider._();

/// The signed-in customer's saved vouchers.
final class VoucherWalletProvider
    extends $AsyncNotifierProvider<VoucherWallet, List<WalletVoucher>> {
  /// The signed-in customer's saved vouchers.
  VoucherWalletProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voucherWalletProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voucherWalletHash();

  @$internal
  @override
  VoucherWallet create() => VoucherWallet();
}

String _$voucherWalletHash() => r'7c6cd51cd57ea59ab0990d1b5c43027f9c334b9b';

/// The signed-in customer's saved vouchers.

abstract class _$VoucherWallet extends $AsyncNotifier<List<WalletVoucher>> {
  FutureOr<List<WalletVoucher>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<WalletVoucher>>, List<WalletVoucher>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<WalletVoucher>>, List<WalletVoucher>>,
              AsyncValue<List<WalletVoucher>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The saved voucher that takes the most off the lines encoded in [linesKey]
/// (see [shippingQuoteKey]), if any.

@ProviderFor(voucherSuggestion)
final voucherSuggestionProvider = VoucherSuggestionFamily._();

/// The saved voucher that takes the most off the lines encoded in [linesKey]
/// (see [shippingQuoteKey]), if any.

final class VoucherSuggestionProvider
    extends
        $FunctionalProvider<
          AsyncValue<VoucherSuggestion?>,
          VoucherSuggestion?,
          FutureOr<VoucherSuggestion?>
        >
    with
        $FutureModifier<VoucherSuggestion?>,
        $FutureProvider<VoucherSuggestion?> {
  /// The saved voucher that takes the most off the lines encoded in [linesKey]
  /// (see [shippingQuoteKey]), if any.
  VoucherSuggestionProvider._({
    required VoucherSuggestionFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'voucherSuggestionProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$voucherSuggestionHash();

  @override
  String toString() {
    return r'voucherSuggestionProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<VoucherSuggestion?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<VoucherSuggestion?> create(Ref ref) {
    final argument = this.argument as String;
    return voucherSuggestion(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VoucherSuggestionProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$voucherSuggestionHash() => r'd114f6b4fd1bb0ec91ad86c9064b50cdc5be404c';

/// The saved voucher that takes the most off the lines encoded in [linesKey]
/// (see [shippingQuoteKey]), if any.

final class VoucherSuggestionFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<VoucherSuggestion?>, String> {
  VoucherSuggestionFamily._()
    : super(
        retry: null,
        name: r'voucherSuggestionProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The saved voucher that takes the most off the lines encoded in [linesKey]
  /// (see [shippingQuoteKey]), if any.

  VoucherSuggestionProvider call(String linesKey) =>
      VoucherSuggestionProvider._(argument: linesKey, from: this);

  @override
  String toString() => r'voucherSuggestionProvider';
}
