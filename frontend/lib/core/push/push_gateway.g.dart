// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_gateway.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pushGateway)
final pushGatewayProvider = PushGatewayProvider._();

final class PushGatewayProvider
    extends $FunctionalProvider<PushGateway, PushGateway, PushGateway>
    with $Provider<PushGateway> {
  PushGatewayProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'pushGatewayProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$pushGatewayHash();

  @$internal
  @override
  $ProviderElement<PushGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PushGateway create(Ref ref) {
    return pushGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushGateway>(value),
    );
  }
}

String _$pushGatewayHash() => r'172dc7ad78854718228eaaffe794c9dd8baaeed9';
