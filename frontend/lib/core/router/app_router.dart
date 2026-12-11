import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/router/redirect_policy.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'package:ecommerce_frontend/core/router/redirect_policy.dart';

part 'app_router.g.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

/// Every page is a typed route in marketplace_routes.dart; this provider only
/// owns the redirect policy. Route classes own their paths.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    observers: [TelemetryNavigatorObserver()],
    initialLocation: const SplashRoute().location,
    refreshListenable: RouterRefresh(ref),
    redirect: (context, state) => resolveRedirect(
      _sessionFor(ref.read(authProvider)),
      matchedLocation: state.matchedLocation,
      location: state.uri,
    ),
    routes: $appRoutes,
  );
}

RedirectSession _sessionFor(AuthState auth) => RedirectSession(
  bootstrapped: auth.bootstrapped,
  signedIn: auth.isLoggedIn,
  admin: auth.user?.isAdmin == true,
);

/// Opens the page a sign-in flow started from (the `next` query value), or
/// home. The splash route's redirect validates `next` and applies the admin
/// rule, so this stays a typed route.
void continueAfterSignIn(BuildContext context, String? next) {
  SplashRoute(next: postLoginLocation(next)).go(context);
}

class RouterRefresh extends ChangeNotifier {
  RouterRefresh(Ref ref) {
    // Only what the redirect reads. A refresh rebuilds the pushed pages, so
    // refreshing on every user update (a verified email, an edited profile)
    // dropped the state of the screen that made it, mid-action.
    ref
      ..listen(
        authProvider.select((auth) => auth.bootstrapped),
        (previous, next) => notifyListeners(),
      )
      ..listen(
        authProvider.select((auth) => auth.isLoggedIn),
        (previous, next) => notifyListeners(),
      )
      ..listen(
        authProvider.select((auth) => auth.user?.isAdmin == true),
        (previous, next) => notifyListeners(),
      );
  }
}
