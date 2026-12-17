// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'active_api_base_url.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The API base URL requests currently reach. Development builds fail over
/// between candidate hosts; media paths resolve against the one that worked.

@ProviderFor(ActiveApiBaseUrl)
final activeApiBaseUrlProvider = ActiveApiBaseUrlProvider._();

/// The API base URL requests currently reach. Development builds fail over
/// between candidate hosts; media paths resolve against the one that worked.
final class ActiveApiBaseUrlProvider
    extends $NotifierProvider<ActiveApiBaseUrl, String> {
  /// The API base URL requests currently reach. Development builds fail over
  /// between candidate hosts; media paths resolve against the one that worked.
  ActiveApiBaseUrlProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeApiBaseUrlProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeApiBaseUrlHash();

  @$internal
  @override
  ActiveApiBaseUrl create() => ActiveApiBaseUrl();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$activeApiBaseUrlHash() => r'84629ab186e5b3a3b52d05ada489039e0504eae6';

/// The API base URL requests currently reach. Development builds fail over
/// between candidate hosts; media paths resolve against the one that worked.

abstract class _$ActiveApiBaseUrl extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String, String>,
              String,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
