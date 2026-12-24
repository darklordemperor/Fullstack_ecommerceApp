// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'signed_in_devices_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(signedInDeviceRepository)
final signedInDeviceRepositoryProvider = SignedInDeviceRepositoryProvider._();

final class SignedInDeviceRepositoryProvider
    extends
        $FunctionalProvider<
          SignedInDeviceRepository,
          SignedInDeviceRepository,
          SignedInDeviceRepository
        >
    with $Provider<SignedInDeviceRepository> {
  SignedInDeviceRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'signedInDeviceRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signedInDeviceRepositoryHash();

  @$internal
  @override
  $ProviderElement<SignedInDeviceRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SignedInDeviceRepository create(Ref ref) {
    return signedInDeviceRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SignedInDeviceRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SignedInDeviceRepository>(value),
    );
  }
}

String _$signedInDeviceRepositoryHash() =>
    r'a0298fb6108e829c52cf4f7e1597ab79e1ab1a63';

/// Where the account is signed in, this device first.

@ProviderFor(SignedInDevices)
final signedInDevicesProvider = SignedInDevicesProvider._();

/// Where the account is signed in, this device first.
final class SignedInDevicesProvider
    extends $AsyncNotifierProvider<SignedInDevices, List<SignedInDevice>> {
  /// Where the account is signed in, this device first.
  SignedInDevicesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'signedInDevicesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$signedInDevicesHash();

  @$internal
  @override
  SignedInDevices create() => SignedInDevices();
}

String _$signedInDevicesHash() => r'c229ff092ffe2026aed66bd360848496ba6924e6';

/// Where the account is signed in, this device first.

abstract class _$SignedInDevices extends $AsyncNotifier<List<SignedInDevice>> {
  FutureOr<List<SignedInDevice>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<SignedInDevice>>, List<SignedInDevice>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<SignedInDevice>>,
                List<SignedInDevice>
              >,
              AsyncValue<List<SignedInDevice>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
