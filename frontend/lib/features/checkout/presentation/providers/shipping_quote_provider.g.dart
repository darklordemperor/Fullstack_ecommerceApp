// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shipping_quote_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(shippingRepository)
final shippingRepositoryProvider = ShippingRepositoryProvider._();

final class ShippingRepositoryProvider
    extends
        $FunctionalProvider<
          ShippingRepository,
          ShippingRepository,
          ShippingRepository
        >
    with $Provider<ShippingRepository> {
  ShippingRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shippingRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shippingRepositoryHash();

  @$internal
  @override
  $ProviderElement<ShippingRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ShippingRepository create(Ref ref) {
    return shippingRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShippingRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShippingRepository>(value),
    );
  }
}

String _$shippingRepositoryHash() =>
    r'0df95c04dc08509fdfb8215c6fa250083ef13668';

/// The delivery charges of the lines encoded in [linesKey] (see
/// [shippingQuoteKey]). An empty selection ships nothing.

@ProviderFor(shippingQuote)
final shippingQuoteProvider = ShippingQuoteFamily._();

/// The delivery charges of the lines encoded in [linesKey] (see
/// [shippingQuoteKey]). An empty selection ships nothing.

final class ShippingQuoteProvider
    extends
        $FunctionalProvider<
          AsyncValue<ShippingQuote>,
          ShippingQuote,
          FutureOr<ShippingQuote>
        >
    with $FutureModifier<ShippingQuote>, $FutureProvider<ShippingQuote> {
  /// The delivery charges of the lines encoded in [linesKey] (see
  /// [shippingQuoteKey]). An empty selection ships nothing.
  ShippingQuoteProvider._({
    required ShippingQuoteFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'shippingQuoteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$shippingQuoteHash();

  @override
  String toString() {
    return r'shippingQuoteProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ShippingQuote> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ShippingQuote> create(Ref ref) {
    final argument = this.argument as String;
    return shippingQuote(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ShippingQuoteProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$shippingQuoteHash() => r'9ffaf10060eb3d5061142a14a71de41215fc28ba';

/// The delivery charges of the lines encoded in [linesKey] (see
/// [shippingQuoteKey]). An empty selection ships nothing.

final class ShippingQuoteFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ShippingQuote>, String> {
  ShippingQuoteFamily._()
    : super(
        retry: null,
        name: r'shippingQuoteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The delivery charges of the lines encoded in [linesKey] (see
  /// [shippingQuoteKey]). An empty selection ships nothing.

  ShippingQuoteProvider call(String linesKey) =>
      ShippingQuoteProvider._(argument: linesKey, from: this);

  @override
  String toString() => r'shippingQuoteProvider';
}
