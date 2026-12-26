import 'dart:async';
import 'dart:developer';

import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/push/push_gateway.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/push/data/repositories/push_repository_impl.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_preferences.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_target.dart';
import 'package:ecommerce_frontend/features/push/domain/repositories/push_repository.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'push_provider.g.dart';

@Riverpod(keepAlive: true)
PushRepository pushRepository(Ref ref) => PushRepositoryImpl(ref.watch(dioProvider));

/// Save-mutation state for [PushPreferencesController], keeping widgets free
/// of local `isSaving` flags and `try/catch`.
@immutable
class PushPreferencesSaveState {
  const PushPreferencesSaveState({
    this.saving = false,
    this.savedSerial = 0,
    this.errorSerial = 0,
    this.lastError,
  });

  final bool saving;
  final int savedSerial;
  final int errorSerial;
  final Object? lastError;

  PushPreferencesSaveState copyWith({
    bool? saving,
    int? savedSerial,
    int? errorSerial,
    Object? lastError,
    bool clearError = false,
  }) => PushPreferencesSaveState(
    saving: saving ?? this.saving,
    savedSerial: savedSerial ?? this.savedSerial,
    errorSerial: errorSerial ?? this.errorSerial,
    lastError: clearError ? null : (lastError ?? this.lastError),
  );
}

/// The signed-in user's per-category push notification switches.
@riverpod
class PushPreferencesController extends _$PushPreferencesController {
  @override
  Future<PushPreferences> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(pushRepositoryProvider).preferences();
  }

  void applySaved(PushPreferences updated) {
    state = AsyncData(updated);
  }
}

/// Persists changes to push notification categories and surfaces save/error
/// serials for UI snackbars.
@riverpod
class PushPreferencesSaver extends _$PushPreferencesSaver {
  @override
  PushPreferencesSaveState build() => const PushPreferencesSaveState();

  Future<void> setCategory(PushCategory category, {required bool enabled}) async {
    if (state.saving) return;
    final current = ref.read(pushPreferencesControllerProvider).value ?? const PushPreferences();
    state = state.copyWith(saving: true, clearError: true);
    try {
      final updated = await ref
          .read(pushRepositoryProvider)
          .updatePreferences(current.withCategory(category, enabled: enabled));
      if (!ref.mounted) return;
      ref.read(pushPreferencesControllerProvider.notifier).applySaved(updated);
      state = state.copyWith(saving: false, savedSerial: state.savedSerial + 1);
    } on Exception catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(saving: false, errorSerial: state.errorSerial + 1, lastError: error);
    }
  }
}

/// Durable push session state: current registered token, plus monotonically
/// increasing serials for foreground banners and tapped notification targets.
@immutable
class PushLifecycleState {
  const PushLifecycleState({
    this.registeredToken,
    this.foregroundSerial = 0,
    this.lastForegroundMessage,
    this.targetSerial = 0,
    this.pendingTarget,
  });

  final String? registeredToken;
  final int foregroundSerial;
  final PushMessage? lastForegroundMessage;
  final int targetSerial;
  final PushTarget? pendingTarget;

  PushLifecycleState copyWith({
    String? registeredToken,
    bool clearRegisteredToken = false,
    int? foregroundSerial,
    PushMessage? lastForegroundMessage,
    int? targetSerial,
    PushTarget? pendingTarget,
    bool clearPendingTarget = false,
  }) => PushLifecycleState(
    registeredToken: clearRegisteredToken ? null : (registeredToken ?? this.registeredToken),
    foregroundSerial: foregroundSerial ?? this.foregroundSerial,
    lastForegroundMessage: lastForegroundMessage ?? this.lastForegroundMessage,
    targetSerial: targetSerial ?? this.targetSerial,
    pendingTarget: clearPendingTarget ? null : (pendingTarget ?? this.pendingTarget),
  );
}

/// Coordinates FCM permission, device-token registration/refresh/removal, and
/// incoming push events while a user is signed in. No-op when
/// [PushGateway.isAvailable] is false.
@Riverpod(keepAlive: true)
class PushLifecycle extends _$PushLifecycle {
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<PushMessage>? _foregroundSub;
  StreamSubscription<PushMessage>? _openedSub;
  bool _checkedInitialMessage = false;

  @override
  PushLifecycleState build() {
    ref.onDispose(_detachSubscriptions);
    return const PushLifecycleState();
  }

  /// Requests permission, registers the device token and attaches push stream
  /// listeners for the signed-in user. No-op when [PushGateway.isAvailable] is
  /// false.
  Future<void> syncForSignedInUser() async {
    final gateway = ref.read(pushGatewayProvider);
    if (!gateway.isAvailable) return;

    _ensureListeners(gateway);

    try {
      final allowed = await gateway.requestPermission();
      if (!ref.mounted) return;
      // The installation ID arrives on gateway.registrations, which
      // _ensureListeners already listens to.
      if (allowed) await gateway.register();
      if (!ref.mounted) return;
      if (!_checkedInitialMessage) {
        _checkedInitialMessage = true;
        final initial = await gateway.initialMessage();
        if (!ref.mounted) return;
        if (initial != null) {
          _emitTarget(.fromData(initial.data));
        }
      }
    } on Exception catch (error) {
      log('Push setup failed', name: 'push', error: error);
    }
  }

  void _ensureListeners(PushGateway gateway) {
    _tokenSub ??= gateway.registrations.listen((token) {
      if (token.trim().isEmpty) return;
      unawaited(_registerToken(token));
    });
    _foregroundSub ??= gateway.foregroundMessages.listen((message) {
      if (!ref.mounted) return;
      state = state.copyWith(
        foregroundSerial: state.foregroundSerial + 1,
        lastForegroundMessage: message,
      );
    });
    _openedSub ??= gateway.openedMessages.listen((message) {
      _emitTarget(.fromData(message.data));
    });
  }

  Future<void> _registerToken(String token) async {
    try {
      await ref.read(pushRepositoryProvider).registerToken(token);
      if (!ref.mounted) return;
      state = state.copyWith(registeredToken: token);
    } on Exception catch (error) {
      log('Push token registration failed', name: 'push', error: error);
    }
  }

  void _emitTarget(PushTarget target) {
    if (!ref.mounted) return;
    state = state.copyWith(targetSerial: state.targetSerial + 1, pendingTarget: target);
  }

  /// Asks the signed-in shell to open [target] (the Open action on a
  /// foreground banner).
  void openTarget(PushTarget target) => _emitTarget(target);

  /// The shell opened the pending target; forget it so it opens once.
  void consumeTarget() {
    if (state.pendingTarget == null) return;
    state = state.copyWith(clearPendingTarget: true);
  }

  /// Removes this device's push token from the API and invalidates it locally.
  /// Called before clearing auth tokens during logout.
  Future<void> unregisterCurrentDevice() async {
    final token = state.registeredToken;
    _detachSubscriptions();
    if (ref.mounted) {
      state = state.copyWith(clearRegisteredToken: true);
    }
    if (token == null || token.isEmpty) return;
    // Both must be told, whatever happens to this provider meanwhile.
    final gateway = ref.read(pushGatewayProvider);
    try {
      await ref.read(pushRepositoryProvider).deleteToken(token);
    } on Exception catch (error) {
      log('Push token server removal failed', name: 'push', error: error);
    }
    try {
      await gateway.unregister();
    } on Exception catch (error) {
      log('Push unregister failed', name: 'push', error: error);
    }
  }

  void _detachSubscriptions() {
    unawaited(_tokenSub?.cancel());
    unawaited(_foregroundSub?.cancel());
    unawaited(_openedSub?.cancel());
    _tokenSub = null;
    _foregroundSub = null;
    _openedSub = null;
  }
}
