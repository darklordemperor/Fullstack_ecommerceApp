// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_name.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The phone's model, such as "Google Pixel 10", sent with a sign-in so that
/// the user recognizes it in their list of devices. Never a name the owner
/// gave it. Null where it is unknown; the API reads a browser by itself.

@ProviderFor(deviceName)
final deviceNameProvider = DeviceNameProvider._();

/// The phone's model, such as "Google Pixel 10", sent with a sign-in so that
/// the user recognizes it in their list of devices. Never a name the owner
/// gave it. Null where it is unknown; the API reads a browser by itself.

final class DeviceNameProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// The phone's model, such as "Google Pixel 10", sent with a sign-in so that
  /// the user recognizes it in their list of devices. Never a name the owner
  /// gave it. Null where it is unknown; the API reads a browser by itself.
  DeviceNameProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceNameProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceNameHash();

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    return deviceName(ref);
  }
}

String _$deviceNameHash() => r'4d87551ab707147769e6d49741517e7571fe7b72';
