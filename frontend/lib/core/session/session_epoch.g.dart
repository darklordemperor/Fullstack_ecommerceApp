// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_epoch.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Changes whenever the authenticated identity changes.
///
/// User-scoped providers watch this value so Riverpod discards data belonging
/// to the previous account without coupling auth to every feature provider.

@ProviderFor(SessionEpoch)
final sessionEpochProvider = SessionEpochProvider._();

/// Changes whenever the authenticated identity changes.
///
/// User-scoped providers watch this value so Riverpod discards data belonging
/// to the previous account without coupling auth to every feature provider.
final class SessionEpochProvider extends $NotifierProvider<SessionEpoch, int> {
  /// Changes whenever the authenticated identity changes.
  ///
  /// User-scoped providers watch this value so Riverpod discards data belonging
  /// to the previous account without coupling auth to every feature provider.
  SessionEpochProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionEpochProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionEpochHash();

  @$internal
  @override
  SessionEpoch create() => SessionEpoch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$sessionEpochHash() => r'0a721ffeab643da64b17ede5baa69c9494df39d3';

/// Changes whenever the authenticated identity changes.
///
/// User-scoped providers watch this value so Riverpod discards data belonging
/// to the previous account without coupling auth to every feature provider.

abstract class _$SessionEpoch extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
