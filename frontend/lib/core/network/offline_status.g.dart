// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'offline_status.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// True while the API cannot be reached. Every request reports what it saw;
/// while offline a small request checks again every few seconds.

@ProviderFor(Offline)
final offlineProvider = OfflineProvider._();

/// True while the API cannot be reached. Every request reports what it saw;
/// while offline a small request checks again every few seconds.
final class OfflineProvider extends $NotifierProvider<Offline, bool> {
  /// True while the API cannot be reached. Every request reports what it saw;
  /// while offline a small request checks again every few seconds.
  OfflineProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offlineProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offlineHash();

  @$internal
  @override
  Offline create() => Offline();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$offlineHash() => r'7336f93ea530fb5ce92ca3f92516806d34d0aeb9';

/// True while the API cannot be reached. Every request reports what it saw;
/// while offline a small request checks again every few seconds.

abstract class _$Offline extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Changes when the app is back online after showing kept answers. Providers
/// of those pages watch it, so they load the current ones.

@ProviderFor(ReconnectEpoch)
final reconnectEpochProvider = ReconnectEpochProvider._();

/// Changes when the app is back online after showing kept answers. Providers
/// of those pages watch it, so they load the current ones.
final class ReconnectEpochProvider
    extends $NotifierProvider<ReconnectEpoch, int> {
  /// Changes when the app is back online after showing kept answers. Providers
  /// of those pages watch it, so they load the current ones.
  ReconnectEpochProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reconnectEpochProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reconnectEpochHash();

  @$internal
  @override
  ReconnectEpoch create() => ReconnectEpoch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$reconnectEpochHash() => r'e3557dba05bf4f7dd07ee25fc1ca28c80f6cd4e4';

/// Changes when the app is back online after showing kept answers. Providers
/// of those pages watch it, so they load the current ones.

abstract class _$ReconnectEpoch extends $Notifier<int> {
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
