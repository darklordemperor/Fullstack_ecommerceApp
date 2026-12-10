// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'file_share.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(fileShareGateway)
final fileShareGatewayProvider = FileShareGatewayProvider._();

final class FileShareGatewayProvider
    extends
        $FunctionalProvider<
          FileShareGateway,
          FileShareGateway,
          FileShareGateway
        >
    with $Provider<FileShareGateway> {
  FileShareGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fileShareGatewayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$fileShareGatewayHash();

  @$internal
  @override
  $ProviderElement<FileShareGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FileShareGateway create(Ref ref) {
    return fileShareGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FileShareGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FileShareGateway>(value),
    );
  }
}

String _$fileShareGatewayHash() => r'f6abc4c7bf432e8bc61bc6bd36b22d02e09286cc';
