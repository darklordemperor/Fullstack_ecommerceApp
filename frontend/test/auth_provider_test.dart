import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/media/image_upload.dart';
import 'package:ecommerce_frontend/core/network/offline_cache.dart';
import 'package:ecommerce_frontend/core/network/offline_store.dart';
import 'package:ecommerce_frontend/core/storage/session_token_datasource.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/sign_out_reason.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/domain/repositories/auth_repository.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const storage = FlutterSecureStorage();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  ProviderContainer containerWith(AuthRepository repository, {String? lastSeen}) {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        if (lastSeen != null)
          offlineCacheProvider.overrideWithValue(OfflineCache(_KeptAccount(lastSeen))),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  // Reading the provider kicks off the async startup bootstrap. Pump the event
  // loop until it settles out of the AuthInitial state.
  Future<AuthState> settle(ProviderContainer container) async {
    for (int i = 0; i < 50; i++) {
      if (container.read(authProvider) is! AuthInitial) break;
      await Future<void>.delayed(.zero);
    }
    return container.read(authProvider);
  }

  group('login and register', () {
    test('login clears loading state when the API request fails', () async {
      final container = containerWith(_FailingAuthRepository());
      final notifier = container.read(authProvider.notifier);

      await expectLater(
        notifier.login('test@example.com', 'abc12345'),
        throwsA(isA<DioException>()),
      );

      expect(container.read(authProvider).loading, isFalse);
      expect(container.read(authProvider).isLoggedIn, isFalse);
    });

    test('register signs in with the new account after registration succeeds', () async {
      final repository = _RegisterThenLoginAuthRepository();
      final container = containerWith(repository);

      await container.read(authProvider.notifier).register({
        'name': 'Test',
        'lastname': 'User',
        'age': 28,
        'gender': 'Other',
        'address': 'Bangkok',
        'profile_image': '',
        'email': 'new@example.com',
        'password': 'abc12345',
        'confirm_password': 'abc12345',
      });

      final state = container.read(authProvider);
      expect(repository.registered, isTrue);
      expect(repository.loginEmail, 'new@example.com');
      expect(repository.loginPassword, 'abc12345');
      expect(state.loading, isFalse);
      expect(state, isA<Authenticated>());
      expect(state.user?.email, 'new@example.com');
    });

    test('a registration photo is uploaded after sign-in and shown on the account', () async {
      final repository = _RegisterWithPhotoRepository();
      final uploads = _ImageUploadFake();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          imageUploadRepositoryProvider.overrideWithValue(uploads),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).register({
        'email': 'photo@example.com',
        'password': 'abc12345',
      }, profilePhoto: .fromList([1, 2, 3]));

      expect(uploads.profileUploads, [
        [1, 2, 3],
      ]);
      expect(container.read(authProvider).user?.profileImage, '/media/images/profile/a.jpg');
    });

    test('a failed registration photo upload keeps the new account signed in', () async {
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(_RegisterWithPhotoRepository()),
          imageUploadRepositoryProvider.overrideWithValue(_ImageUploadFake(fail: true)),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).register({
        'email': 'photo@example.com',
        'password': 'abc12345',
      }, profilePhoto: .fromList([1]));

      final state = container.read(authProvider);
      expect(state, isA<Authenticated>());
      expect(state.user?.profileImage, isNull);
    });
  });

  // These cover the "user opens the app after it was killed" path: the session
  // must be restored from secure storage — or safely dropped — without ever
  // stranding the app in a half-authenticated state.
  group('app open / killed-state session restore', () {
    test('restores an authenticated session from a valid stored token', () async {
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.token: _jwt(ttl: const Duration(hours: 1)),
      });
      final repository = _RestoreAuthRepository();
      final container = containerWith(repository);

      final state = await settle(container);

      expect(repository.meCalled, isTrue);
      expect(state, isA<Authenticated>());
      expect(state.isLoggedIn, isTrue);
      expect(state.bootstrapped, isTrue);
    });

    test('the account as last seen opens the app, and the API corrects it', () async {
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.token: _jwt(ttl: const Duration(hours: 1)),
      });
      final container = containerWith(_RestoreAuthRepository(), lastSeen: 'Before');
      final names = <String?>[];
      container.listen(authProvider, (_, next) => names.add(next.user?.name));
      await pumpEventQueue();

      expect(names, hasLength(2));
      expect(names.first, 'Before');
      expect(names.last, isNot('Before'));
    });

    test('the account as last seen stays while the API is unavailable, not once refused', () async {
      for (final refused in [false, true]) {
        FlutterSecureStorage.setMockInitialValues({
          StorageKeys.token: _jwt(ttl: const Duration(hours: 1)),
        });
        final container = containerWith(
          _RestoreAuthRepository(failMe: true, refused: refused),
          lastSeen: 'Before',
        )..listen(authProvider, (_, _) {});
        await pumpEventQueue();

        expect(container.read(authProvider).isLoggedIn, !refused);
        expect(await storage.read(key: StorageKeys.token), refused ? isNull : isNotNull);
      }
    });

    test('expired stored token ends unauthenticated and is cleared', () async {
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.token: _jwt(ttl: const Duration(hours: -1)),
      });
      final repository = _RestoreAuthRepository();
      final container = containerWith(repository);

      final state = await settle(container);

      // A locally-known-expired token must not waste a doomed /me round trip.
      expect(repository.meCalled, isFalse);
      expect(state, isA<Unauthenticated>());
      expect(state.signOutReason, SignOutReason.sessionExpired);
      expect(await storage.read(key: StorageKeys.token), isNull);
    });

    test('no connection during restore keeps the token for the next start', () async {
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.token: _jwt(ttl: const Duration(hours: 1)),
      });
      final repository = _RestoreAuthRepository(failMe: true);
      final container = containerWith(repository);

      final state = await settle(container);

      expect(repository.meCalled, isTrue);
      expect(state, isA<Unauthenticated>());
      expect(state.signOutReason, SignOutReason.sessionNotRestored);
      expect(await storage.read(key: StorageKeys.token), isNotNull);
    });

    test('a refused /me during restore clears the token', () async {
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.token: _jwt(ttl: const Duration(hours: 1)),
      });
      final container = containerWith(_RestoreAuthRepository(failMe: true, refused: true));

      final state = await settle(container);

      expect(state.signOutReason, SignOutReason.sessionNotRestored);
      expect(await storage.read(key: StorageKeys.token), isNull);
    });

    test('bootstrap without a stored token ends unauthenticated', () async {
      final container = containerWith(_RestoreAuthRepository());

      final state = await settle(container);

      expect(state, isA<Unauthenticated>());
      expect(state.bootstrapped, isTrue);
    });

    test('expired access token with a refresh token still restores via /me', () async {
      // With a refresh token present, an expired access token must NOT short
      // circuit to logout: /me proceeds (the network interceptor refreshes it).
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.token: _jwt(ttl: const Duration(hours: -1)),
        StorageKeys.refreshToken: 'stored-refresh-token',
      });
      final repository = _RestoreAuthRepository();
      final container = containerWith(repository);

      final state = await settle(container);

      expect(
        repository.meCalled,
        isTrue,
        reason: 'must not bail early when a refresh token exists',
      );
      expect(state, isA<Authenticated>());
    });
  });

  group('mid-session 401 and logout', () {
    test('handleUnauthorized drops an authenticated session and clears the token', () async {
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.token: _jwt(ttl: const Duration(hours: 1)),
      });
      final container = containerWith(_RestoreAuthRepository());
      final notifier = container.read(authProvider.notifier);
      expect(await settle(container), isA<Authenticated>());

      notifier.handleUnauthorized();
      await Future<void>.delayed(.zero);

      final state = container.read(authProvider);
      expect(state, isA<Unauthenticated>());
      expect(state.signOutReason, SignOutReason.sessionExpired);
      expect(await storage.read(key: StorageKeys.token), isNull);
    });

    test('handleUnauthorized is ignored when there is no active session', () async {
      final container = containerWith(_RestoreAuthRepository());
      final notifier = container.read(authProvider.notifier);
      expect(await settle(container), isA<Unauthenticated>());

      notifier.handleUnauthorized();

      // A wrong password mid-login is not an expired session: state unchanged.
      expect(container.read(authProvider), isA<Unauthenticated>());
    });

    test('changePassword stores the new token pair and keeps the session', () async {
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.token: _jwt(ttl: const Duration(hours: 1)),
        StorageKeys.refreshToken: 'old-refresh',
      });
      final repository = _ChangePasswordAuthRepository();
      final container = containerWith(repository);
      final notifier = container.read(authProvider.notifier);
      expect(await settle(container), isA<Authenticated>());

      await notifier.changePassword('abc12345', 'N3w-Password');

      expect(repository.currentPassword, 'abc12345');
      expect(repository.newPassword, 'N3w-Password');
      expect(container.read(authProvider), isA<Authenticated>());
      expect(await storage.read(key: StorageKeys.token), 'rotated-access');
      expect(await storage.read(key: StorageKeys.refreshToken), 'rotated-refresh');
    });

    test('logout clears the stored token', () async {
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.token: _jwt(ttl: const Duration(hours: 1)),
      });
      final container = containerWith(_RestoreAuthRepository());
      final notifier = container.read(authProvider.notifier);
      expect(await settle(container), isA<Authenticated>());

      await notifier.logout(reason: .sessionExpired);

      final state = container.read(authProvider);
      expect(state, isA<Unauthenticated>());
      expect(state.signOutReason, SignOutReason.sessionExpired);
      expect(await storage.read(key: StorageKeys.token), isNull);
    });
  });
}

/// Builds a syntactically valid JWT whose `exp` claim is [ttl] from now
/// (negative [ttl] produces an already-expired token). The signature segment is
/// a placeholder — the client only decodes `exp`; the backend verifies signing.
String _jwt({required Duration ttl}) {
  String seg(Map<String, dynamic> claims) =>
      base64Url.encode(utf8.encode(jsonEncode(claims))).replaceAll('=', '');
  final exp = DateTime.now().add(ttl).millisecondsSinceEpoch ~/ 1000;
  return '${seg({'alg': 'HS256', 'typ': 'JWT'})}.${seg({'exp': exp})}.sig';
}

/// Base fake implementing the full [AuthRepository] contract; each test
/// subclass overrides only the methods it exercises.
class _FakeAuthRepository implements AuthRepository {
  @override
  Future<({String token, String refreshToken, UserModel user})> login(
    String email,
    String password, {
    String? twoFactorCode,
  }) => throw UnimplementedError();

  @override
  Future<UserModel> register(Map<String, dynamic> body) => throw UnimplementedError();

  @override
  Future<UserModel> me() => throw UnimplementedError();

  @override
  Future<UserModel> updateProfile(Map<String, dynamic> body) => throw UnimplementedError();

  @override
  Future<void> applySeller(String shopName, String shopLocation, String taxPayerNumber) =>
      throw UnimplementedError();

  @override
  Future<({String token, String refreshToken, UserModel user})> changePassword(
    String currentPassword,
    String newPassword,
  ) => throw UnimplementedError();

  @override
  Future<void> requestPasswordReset(String email) => throw UnimplementedError();

  @override
  Future<void> resetPassword(String email, String code, String newPassword) =>
      throw UnimplementedError();

  @override
  Future<void> requestEmailVerification() => throw UnimplementedError();

  @override
  Future<UserModel> verifyEmail(String code) => throw UnimplementedError();

  @override
  Future<void> deleteAccount(String password) => throw UnimplementedError();

  @override
  Future<void> logout(String refreshToken) => throw UnimplementedError();

  @override
  Future<void> requestEmailChange(String newEmail, String password) => throw UnimplementedError();

  @override
  Future<UserModel> confirmEmailChange(String code) => throw UnimplementedError();
}

/// Signed-in session that accepts a password change and returns a new pair.
class _ChangePasswordAuthRepository extends _RestoreAuthRepository {
  String? currentPassword;
  String? newPassword;

  @override
  Future<({String token, String refreshToken, UserModel user})> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    this.currentPassword = currentPassword;
    this.newPassword = newPassword;
    return (
      token: 'rotated-access',
      refreshToken: 'rotated-refresh',
      user: _user('restored@example.com'),
    );
  }
}

class _FailingAuthRepository extends _FakeAuthRepository {
  @override
  Future<({String token, String refreshToken, UserModel user})> login(
    String email,
    String password, {
    String? twoFactorCode,
  }) {
    throw DioException.connectionTimeout(
      timeout: const Duration(seconds: 20),
      requestOptions: RequestOptions(path: '/auth/login'),
    );
  }
}

class _RegisterThenLoginAuthRepository extends _FakeAuthRepository {
  bool registered = false;
  String? loginEmail;
  String? loginPassword;

  @override
  Future<UserModel> register(Map<String, dynamic> body) async {
    registered = true;
    return _user(body['email'].toString());
  }

  @override
  Future<({String token, String refreshToken, UserModel user})> login(
    String email,
    String password, {
    String? twoFactorCode,
  }) async {
    loginEmail = email;
    loginPassword = password;
    return (token: 'token', refreshToken: 'refresh-token', user: _user(email));
  }
}

class _RegisterWithPhotoRepository extends _RegisterThenLoginAuthRepository {
  @override
  Future<UserModel> me() async => .fromJson({
    'id': 'u1',
    'email': loginEmail,
    'role': ['customer'],
    'profile_image': '/media/images/profile/a.jpg',
  });
}

class _ImageUploadFake implements ImageUploadRepository {
  _ImageUploadFake({this.fail = false});

  final bool fail;
  final profileUploads = <List<int>>[];

  @override
  Future<UploadedImage> uploadProfileImage(Uint8List bytes, String fileName) async {
    if (fail) throw DioException(requestOptions: RequestOptions(path: '/users/me/profile-image'));
    profileUploads.add(bytes.toList());
    return const UploadedImage(
      url: '/media/images/profile/a.jpg',
      thumbnailUrl: '/media/images/profile/a-thumb.jpg',
      width: 300,
      height: 300,
    );
  }

  @override
  Future<UploadedImage> uploadProductImage(Uint8List bytes, String fileName) =>
      throw UnimplementedError();

  @override
  Future<UploadedImage> uploadReviewPhoto(String productId, Uint8List bytes, String fileName) =>
      throw UnimplementedError();
}

/// Fake used by the startup-restore tests. Records whether `/me` was called so
/// tests can assert the expired-token short circuit, and can be told to fail
/// `/me` to simulate a network/server error during restore.
class _RestoreAuthRepository extends _FakeAuthRepository {
  _RestoreAuthRepository({this.failMe = false, this.refused = false});

  final bool failMe;

  /// The API answered and said no, instead of not answering.
  final bool refused;
  bool meCalled = false;

  @override
  Future<UserModel> me() async {
    meCalled = true;
    if (failMe) {
      final request = RequestOptions(path: '/users/me');
      if (refused) {
        throw DioException.badResponse(
          statusCode: 401,
          requestOptions: request,
          response: Response(requestOptions: request, statusCode: 401),
        );
      }
      throw DioException.connectionTimeout(
        timeout: const Duration(seconds: 20),
        requestOptions: RequestOptions(path: '/users/me'),
      );
    }
    return _user('restored@example.com');
  }
}

UserModel _user(String email) {
  return UserModel(
    id: 'u1',
    name: 'Test',
    lastname: 'User',
    age: 28,
    gender: 'Other',
    email: email,
    role: const ['customer'],
  );
}

/// The kept pages of an account called [name].
class _KeptAccount implements OfflineStore {
  _KeptAccount(this.name);

  final String name;

  @override
  Future<String?> read() async => jsonEncode({
    '/users/me?': jsonEncode([
      null,
      {
        'data': {'id': 'u1', 'name': name},
      },
    ]),
  });

  @override
  Future<void> write(String text) async {}

  @override
  Future<void> delete() async {}
}
