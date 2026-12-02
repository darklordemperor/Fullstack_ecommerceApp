import 'package:ecommerce_frontend/core/router/app_router.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // A router refresh rebuilds the pushed pages, so a screen awaiting an
  // action (email verification) lost its state and never popped. Only what
  // the redirect reads may refresh it.
  test('the router refreshes for sign-in changes, not for user detail updates', () async {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_AuthDriver.new)],
    );
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);
    addTearDown(router.dispose);
    var refreshes = 0;
    router.routeInformationProvider.addListener(() => refreshes++);
    final auth = container.read(authProvider.notifier) as _AuthDriver;
    Future<void> settle() => Future<void>.delayed(Duration.zero);

    auth.set(Authenticated(_user(verified: true)));
    await settle();
    auth.set(Authenticated(_user(verified: true, name: 'Ada K.')));
    await settle();
    expect(refreshes, 0, reason: 'a verified email or edited profile changes no route');

    auth.set(const Unauthenticated());
    await settle();
    expect(refreshes, greaterThan(0), reason: 'signing out must re-run the redirect');

    final afterSignOut = refreshes;
    auth.set(Authenticated(_user(verified: true, admin: true)));
    await settle();
    expect(refreshes, greaterThan(afterSignOut), reason: 'an admin sign-in must re-run it');
  });
}

class _AuthDriver extends Auth {
  @override
  AuthState build() => Authenticated(_user(verified: false));

  void set(AuthState next) => state = next;
}

UserModel _user({required bool verified, String name = 'Ada', bool admin = false}) => UserModel(
      id: 'u1',
      name: name,
      lastname: 'Lovelace',
      age: 30,
      gender: 'Other',
      email: 'ada@example.com',
      role: admin ? const ['admin'] : const ['customer'],
      emailVerified: verified,
    );
