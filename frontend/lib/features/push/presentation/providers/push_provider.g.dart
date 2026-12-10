// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pushRepository)
final pushRepositoryProvider = PushRepositoryProvider._();

final class PushRepositoryProvider
    extends $FunctionalProvider<PushRepository, PushRepository, PushRepository>
    with $Provider<PushRepository> {
  PushRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushRepositoryHash();

  @$internal
  @override
  $ProviderElement<PushRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PushRepository create(Ref ref) {
    return pushRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushRepository>(value),
    );
  }
}

String _$pushRepositoryHash() => r'97a8395c64eb1a42801c0cd7cec30ccad0346567';

/// The signed-in user's per-category push notification switches.

@ProviderFor(PushPreferencesController)
final pushPreferencesControllerProvider = PushPreferencesControllerProvider._();

/// The signed-in user's per-category push notification switches.
final class PushPreferencesControllerProvider
    extends $AsyncNotifierProvider<PushPreferencesController, PushPreferences> {
  /// The signed-in user's per-category push notification switches.
  PushPreferencesControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushPreferencesControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushPreferencesControllerHash();

  @$internal
  @override
  PushPreferencesController create() => PushPreferencesController();
}

String _$pushPreferencesControllerHash() =>
    r'3120d6d633f699ae5347daa5bc4334c5b52d50a6';

/// The signed-in user's per-category push notification switches.

abstract class _$PushPreferencesController
    extends $AsyncNotifier<PushPreferences> {
  FutureOr<PushPreferences> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PushPreferences>, PushPreferences>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PushPreferences>, PushPreferences>,
              AsyncValue<PushPreferences>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Persists changes to push notification categories and surfaces save/error
/// serials for UI snackbars.

@ProviderFor(PushPreferencesSaver)
final pushPreferencesSaverProvider = PushPreferencesSaverProvider._();

/// Persists changes to push notification categories and surfaces save/error
/// serials for UI snackbars.
final class PushPreferencesSaverProvider
    extends $NotifierProvider<PushPreferencesSaver, PushPreferencesSaveState> {
  /// Persists changes to push notification categories and surfaces save/error
  /// serials for UI snackbars.
  PushPreferencesSaverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushPreferencesSaverProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushPreferencesSaverHash();

  @$internal
  @override
  PushPreferencesSaver create() => PushPreferencesSaver();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushPreferencesSaveState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushPreferencesSaveState>(value),
    );
  }
}

String _$pushPreferencesSaverHash() =>
    r'fe8f856e5d743eec414205666e07f1a9049f936c';

/// Persists changes to push notification categories and surfaces save/error
/// serials for UI snackbars.

abstract class _$PushPreferencesSaver
    extends $Notifier<PushPreferencesSaveState> {
  PushPreferencesSaveState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<PushPreferencesSaveState, PushPreferencesSaveState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PushPreferencesSaveState, PushPreferencesSaveState>,
              PushPreferencesSaveState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Coordinates FCM permission, device-token registration/refresh/removal, and
/// incoming push events while a user is signed in. No-op when
/// [PushGateway.isAvailable] is false.

@ProviderFor(PushLifecycle)
final pushLifecycleProvider = PushLifecycleProvider._();

/// Coordinates FCM permission, device-token registration/refresh/removal, and
/// incoming push events while a user is signed in. No-op when
/// [PushGateway.isAvailable] is false.
final class PushLifecycleProvider
    extends $NotifierProvider<PushLifecycle, PushLifecycleState> {
  /// Coordinates FCM permission, device-token registration/refresh/removal, and
  /// incoming push events while a user is signed in. No-op when
  /// [PushGateway.isAvailable] is false.
  PushLifecycleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushLifecycleProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushLifecycleHash();

  @$internal
  @override
  PushLifecycle create() => PushLifecycle();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushLifecycleState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushLifecycleState>(value),
    );
  }
}

String _$pushLifecycleHash() => r'af85ea71b58a38640e7c11d60a58b11e431d4434';

/// Coordinates FCM permission, device-token registration/refresh/removal, and
/// incoming push events while a user is signed in. No-op when
/// [PushGateway.isAvailable] is false.

abstract class _$PushLifecycle extends $Notifier<PushLifecycleState> {
  PushLifecycleState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PushLifecycleState, PushLifecycleState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PushLifecycleState, PushLifecycleState>,
              PushLifecycleState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
