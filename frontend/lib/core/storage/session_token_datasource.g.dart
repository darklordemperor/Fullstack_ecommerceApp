// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_token_datasource.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Injected so tests can substitute a fake.

@ProviderFor(sessionTokenDatasource)
final sessionTokenDatasourceProvider = SessionTokenDatasourceProvider._();

/// Injected so tests can substitute a fake.

final class SessionTokenDatasourceProvider
    extends
        $FunctionalProvider<
          SessionTokenDatasource,
          SessionTokenDatasource,
          SessionTokenDatasource
        >
    with $Provider<SessionTokenDatasource> {
  /// Injected so tests can substitute a fake.
  SessionTokenDatasourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionTokenDatasourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionTokenDatasourceHash();

  @$internal
  @override
  $ProviderElement<SessionTokenDatasource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SessionTokenDatasource create(Ref ref) {
    return sessionTokenDatasource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionTokenDatasource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionTokenDatasource>(value),
    );
  }
}

String _$sessionTokenDatasourceHash() =>
    r'6f1c5f8d4e26ec462a5e16cc31dd9f752aa8ce3b';
