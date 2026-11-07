// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dio_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Platform secure storage (Keychain on iOS, EncryptedSharedPreferences on
/// Android). Injected so tests can substitute a fake.

@ProviderFor(secureStorage)
final secureStorageProvider = SecureStorageProvider._();

/// Platform secure storage (Keychain on iOS, EncryptedSharedPreferences on
/// Android). Injected so tests can substitute a fake.

final class SecureStorageProvider
    extends $FunctionalProvider<FlutterSecureStorage, FlutterSecureStorage, FlutterSecureStorage>
    with $Provider<FlutterSecureStorage> {
  /// Platform secure storage (Keychain on iOS, EncryptedSharedPreferences on
  /// Android). Injected so tests can substitute a fake.
  SecureStorageProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'secureStorageProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$secureStorageHash();

  @$internal
  @override
  $ProviderElement<FlutterSecureStorage> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FlutterSecureStorage create(Ref ref) {
    return secureStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FlutterSecureStorage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FlutterSecureStorage>(value),
    );
  }
}

String _$secureStorageHash() => r'0cd1b80f91784467390034386f925a0be155bfbd';

/// Shared HTTP client. Repositories receive this instance through their
/// constructors, so the network layer can be mocked in tests and swapped per
/// environment.

@ProviderFor(dio)
final dioProvider = DioProvider._();

/// Shared HTTP client. Repositories receive this instance through their
/// constructors, so the network layer can be mocked in tests and swapped per
/// environment.

final class DioProvider extends $FunctionalProvider<Dio, Dio, Dio> with $Provider<Dio> {
  /// Shared HTTP client. Repositories receive this instance through their
  /// constructors, so the network layer can be mocked in tests and swapped per
  /// environment.
  DioProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'dioProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$dioHash();

  @$internal
  @override
  $ProviderElement<Dio> $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  Dio create(Ref ref) {
    return dio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Dio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Dio>(value),
    );
  }
}

String _$dioHash() => r'7383afcf6d3ecefd787e140e0fa4e208337eb9bd';
