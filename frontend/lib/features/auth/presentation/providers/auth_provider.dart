import 'dart:async';
import 'dart:developer';

import 'package:ecommerce_frontend/core/media/image_upload.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/network/last_answers.dart';
import 'package:ecommerce_frontend/core/network/offline_cache.dart';
import 'package:ecommerce_frontend/core/network/offline_interceptor.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/core/storage/session_token_datasource.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/core/utils/jwt.dart';
import 'package:ecommerce_frontend/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/sign_out_reason.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/domain/repositories/auth_repository.dart';
import 'package:ecommerce_frontend/features/auth/domain/usecases/auth_usecases.dart';
import 'package:ecommerce_frontend/features/push/presentation/providers/push_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_provider.g.dart';

/// Binds the [AuthRepository] contract to its Dio-backed implementation.
/// Overriding this provider (with a fake) in a test re-routes the whole auth
/// flow, since every use case is built from it.
@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) => AuthRepositoryImpl(ref.watch(dioProvider));

/// Session state modeled as a sealed hierarchy so impossible combinations
/// (e.g. "loading and errored at the same time") cannot be represented.
///
/// The convenience getters keep widget code readable without exhaustive
/// switches at every call site; pattern matching is available when a screen
/// needs to handle every variant explicitly.
sealed class AuthState {
  const AuthState();

  UserModel? get user => null;
  bool get isLoggedIn => user != null;

  /// Whether the startup session restore has finished.
  bool get bootstrapped => true;

  /// Whether a login/register request is in flight.
  bool get loading => false;

  /// Why the user was signed out, for the login screen to explain.
  SignOutReason? get signOutReason => null;
}

/// Startup: session restore from secure storage has not finished yet.
class AuthInitial extends AuthState {
  const AuthInitial();

  @override
  bool get bootstrapped => false;
}

/// A login or register request is in flight.
class Authenticating extends AuthState {
  const Authenticating();

  @override
  bool get loading => true;
}

/// A user is signed in with a stored, unexpired token.
class Authenticated extends AuthState {
  const Authenticated(this.user);

  @override
  final UserModel user;
}

/// No valid session; [message] optionally explains why (expired, restore
/// failure, explicit logout).
class Unauthenticated extends AuthState {
  const Unauthenticated({this.signOutReason});

  @override
  @override
  final SignOutReason? signOutReason;
}

@Riverpod(keepAlive: true)
class Auth extends _$Auth {
  AuthRepository get _repository => ref.read(authRepositoryProvider);
  SessionTokenDatasource get _tokens => ref.read(sessionTokenDatasourceProvider);

  // Use cases wrap the repository so this view model stays a thin coordinator
  // of state transitions rather than a home for business flow.
  LoginUseCase get _login => LoginUseCase(_repository);
  RegisterUseCase get _register => RegisterUseCase(_repository);
  GetCurrentUserUseCase get _getCurrentUser => GetCurrentUserUseCase(_repository);
  UpdateProfileUseCase get _updateProfile => UpdateProfileUseCase(_repository);
  ChangePasswordUseCase get _changePassword => ChangePasswordUseCase(_repository);
  ResetPasswordUseCase get _resetPassword => ResetPasswordUseCase(_repository);
  VerifyEmailUseCase get _verifyEmail => VerifyEmailUseCase(_repository);
  ChangeEmailUseCase get _changeEmail => ChangeEmailUseCase(_repository);
  DeleteAccountUseCase get _deleteAccount => DeleteAccountUseCase(_repository);

  @override
  AuthState build() {
    ref.listen(offlineProvider, (previous, offline) {
      if (previous == true && !offline) unawaited(_afterReconnect());
    });
    unawaited(_bootstrap());
    return const AuthInitial();
  }

  /// Restores the session from secure storage on startup. Only applies its
  /// result while the state is still [AuthInitial] so an explicit login that
  /// finishes first is never overwritten.
  Future<void> _bootstrap() async {
    final tokens = _tokens;
    final getCurrentUser = _getCurrentUser;
    final (token, refreshToken, storedMessage) = await (
      tokens.readToken(),
      tokens.readRefreshToken(),
      tokens.takeAuthMessage(),
    ).wait;
    if (!ref.mounted) return;
    if (token == null) {
      unawaited(_forgetOfflinePages());
      // Older app versions stored the sign-out text itself; any left means
      // the session expired. Reading it also clears it.
      _finishBootstrap(
        Unauthenticated(signOutReason: storedMessage == null ? null : .sessionExpired),
      );
      return;
    }
    // A locally-expired access token is only fatal when there is no refresh
    // token to renew it; otherwise the /me call below refreshes transparently
    // via the network interceptor.
    final hasRefresh = refreshToken != null && refreshToken.isNotEmpty;
    if (isJwtExpired(token) && !hasRefresh) {
      await tokens.clearTokens();
      if (!ref.mounted) return;
      _finishBootstrap(const Unauthenticated(signOutReason: .sessionExpired));
      return;
    }
    // The account as last seen opens the app; the check below corrects it, and
    // the API decides about every request anyway.
    final lastUser = await ref.read(lastAnswersProvider).read(ApiPaths.me, UserModel.fromJson);
    final lastSeen = lastUser == null ? null : Authenticated(lastUser);
    if (lastSeen != null) _finishBootstrap(lastSeen);
    try {
      final user = await getCurrentUser();
      if (!ref.mounted) return;
      _finishBootstrap(Authenticated(user), lastSeen: lastSeen);
    } on Exception catch (error) {
      if (!ref.mounted) return;
      log('Auth bootstrap failed', name: 'auth', error: error);
      final unreachable = isApiUnreachable(error);
      // Without an answer the session may still be good: keep it for later.
      if (!unreachable) await _clearTokens();
      if (!ref.mounted || (unreachable && lastSeen != null)) return;
      _finishBootstrap(
        const Unauthenticated(signOutReason: .sessionNotRestored),
        lastSeen: lastSeen,
      );
    }
  }

  /// Loads the current account after a time without a connection, and restores
  /// a session that could not be checked at startup.
  Future<void> _afterReconnect() async {
    switch (state) {
      case Authenticated(user: final before):
        try {
          final user = await _getCurrentUser();
          if (!ref.mounted) return;
          if (identical(state.user, before)) state = Authenticated(user);
        } on Exception catch (error) {
          log('Account not reloaded after reconnecting', name: 'auth', error: error);
        }
      case Unauthenticated(signOutReason: .sessionNotRestored):
        if (await _tokens.readToken() == null || !ref.mounted) return;
        state = const AuthInitial();
        await _bootstrap();
      default:
    }
  }

  void _finishBootstrap(AuthState result, {AuthState? lastSeen}) {
    if (!ref.mounted) return;
    if (state is AuthInitial || identical(state, lastSeen)) state = result;
  }

  Future<void> _persistTokens(String token, String refreshToken) =>
      _tokens.saveTokens(token, refreshToken: refreshToken);

  /// Also forgets the pages kept for reading offline: they are this account's.
  /// Signing out does not wait for their file; one left behind by a killed app
  /// goes at the next start or sign-in.
  Future<void> _clearTokens() async {
    try {
      await _tokens.clearTokens();
    } finally {
      // After the tokens: a request that still used one is then not kept.
      if (ref.mounted) unawaited(_forgetOfflinePages());
    }
  }

  Future<void> _forgetOfflinePages() async {
    try {
      await ref.read(offlineCacheProvider).clear();
    } on Exception catch (error) {
      log('Offline pages not deleted', name: 'auth', error: error);
    }
  }

  Future<void> login(String email, String password, {String? twoFactorCode}) async {
    final previous = state;
    state = const Authenticating();
    try {
      final result = await _login(email, password, twoFactorCode: twoFactorCode);
      await _persistTokens(result.token, result.refreshToken);
      if (!ref.mounted) return;
      state = Authenticated(result.user);
      ref.read(sessionEpochProvider.notifier).advance();
      unawaited(AnalyticsLog.event('login', parameters: {'method': 'password'}));
    } catch (_) {
      if (ref.mounted) state = previous;
      rethrow;
    }
  }

  /// Creates the account and signs in. A [profilePhoto] is uploaded once the
  /// session exists; the account is kept even if that upload fails, and the
  /// photo can be added from the profile later.
  Future<void> register(Map<String, dynamic> body, {Uint8List? profilePhoto}) async {
    final previous = state;
    state = const Authenticating();
    try {
      await _register(body);
      final result = await _login(body['email'].toString().trim(), body['password'].toString());
      await _persistTokens(result.token, result.refreshToken);
      final user = profilePhoto == null
          ? result.user
          : await _withProfilePhoto(result.user, profilePhoto);
      if (!ref.mounted) return;
      state = Authenticated(user);
      ref.read(sessionEpochProvider.notifier).advance();
      unawaited(AnalyticsLog.event('sign_up', parameters: {'method': 'password'}));
    } catch (_) {
      if (ref.mounted) state = previous;
      rethrow;
    }
  }

  /// Uploads the registration photo; on failure the new account keeps
  /// [user] without one, and the photo can be added from the profile.
  Future<UserModel> _withProfilePhoto(UserModel user, Uint8List photo) async {
    try {
      await ref.read(imageUploadRepositoryProvider).uploadProfileImage(photo, 'profile.jpg');
      return await _getCurrentUser();
    } on Exception catch (error) {
      log('Profile photo upload after registration failed: $error', name: 'auth');
      return user;
    }
  }

  Future<void> refreshMe() async {
    final user = await _getCurrentUser();
    if (!ref.mounted) return;
    state = Authenticated(user);
  }

  Future<void> updateProfile(Map<String, dynamic> body) async {
    final user = await _updateProfile(body);
    if (!ref.mounted) return;
    state = Authenticated(user);
  }

  /// Changes the password and stores the token pair the server issues for this
  /// device; every other session was ended server-side. The account does not
  /// change, so the session epoch is not advanced and account-scoped state
  /// (cart, orders) is kept. Errors are rethrown for the form to show.
  Future<void> changePassword(String currentPassword, String newPassword) async {
    final result = await _changePassword(currentPassword, newPassword);
    await _persistTokens(result.token, result.refreshToken);
    if (!ref.mounted) return;
    state = Authenticated(result.user);
    unawaited(AnalyticsLog.event('password_change'));
  }

  /// Emails a password reset code. Session state is unchanged: the user is
  /// signed out while recovering access.
  Future<void> requestPasswordReset(String email) => _resetPassword.requestCode(email);

  /// Sets a new password with the emailed code. Every session is ended
  /// server-side; the user signs in afterwards.
  Future<void> resetPassword(String email, String code, String newPassword) =>
      _resetPassword(email, code, newPassword);

  /// Emails a verification code to the signed-in user.
  Future<void> requestEmailVerification() => _verifyEmail.requestCode();

  /// Confirms the email and keeps the session with the updated user.
  Future<void> verifyEmail(String code) async {
    final user = await _verifyEmail(code);
    if (!ref.mounted) return;
    state = Authenticated(user);
  }

  /// Emails a code to the address the account should move to.
  Future<void> requestEmailChange(String newEmail, String password) =>
      _changeEmail.requestCode(newEmail, password);

  /// Moves the account to the new address and keeps the session.
  Future<void> confirmEmailChange(String code) async {
    final user = await _changeEmail(code);
    if (!ref.mounted) return;
    state = Authenticated(user);
  }

  /// Deletes the account, then drops the local session like a logout. The
  /// server already ended every session, so no logout call is made. Errors
  /// are rethrown with the session untouched.
  Future<void> deleteAccount(String password) async {
    await _deleteAccount(password);
    await _clearTokens();
    if (!ref.mounted) return;
    state = const Unauthenticated(signOutReason: .accountDeleted);
    ref.read(sessionEpochProvider.notifier).advance();
    unawaited(AnalyticsLog.event('account_delete'));
  }

  Future<void> logout({SignOutReason? reason}) async {
    await ref.read(pushLifecycleProvider.notifier).unregisterCurrentDevice();
    if (!ref.mounted) return;
    final refreshToken = await _tokens.readRefreshToken();
    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        await _repository.logout(refreshToken);
      } catch (error) {
        // Best-effort: always clear local state even if the server call fails.
        debugPrint('Sign-out not sent: $error');
      }
    }
    await _clearTokens();
    if (!ref.mounted) return;
    state = Unauthenticated(signOutReason: reason);
    ref.read(sessionEpochProvider.notifier).advance();
  }

  Future<void> _clearTokensAfterUnauthorized() async {
    try {
      await _clearTokens();
    } on Exception catch (error, stack) {
      Crash.error(error, stack, reason: 'clearing tokens after a 401');
    }
  }

  /// Called by the network layer when a 401 could not be recovered by a token
  /// refresh. Drops the session so the router redirects to login. Ignored while
  /// a login attempt is in flight — a wrong password is not an expired session.
  void handleUnauthorized() {
    if (state is! Authenticated) return;
    unawaited(_clearTokensAfterUnauthorized());
    state = const Unauthenticated(signOutReason: .sessionExpired);
    ref.read(sessionEpochProvider.notifier).advance();
  }
}
