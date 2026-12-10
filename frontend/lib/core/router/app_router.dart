import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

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
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loggedIn = auth.isLoggedIn;
      final splashRoute = state.matchedLocation == splashPath;
      // Public pages open with or without a session: shared marketplace
      // links and the privacy policy (linked from registration).
      final publicMarketplace =
          isPublicMarketplaceLocation(state.matchedLocation) ||
          isPublicDocumentLocation(state.matchedLocation);
      final authRoute = isSignedOutLocation(state.matchedLocation);
      final adminRoute = state.matchedLocation == adminPath;
      final adminOnly = auth.user?.isAdmin == true;
      if (!auth.bootstrapped) {
        if (splashRoute || publicMarketplace) return null;
        return SplashRoute(next: postLoginLocation(state.uri.toString())).location;
      }
      if (splashRoute) {
        final next = postLoginLocation(state.uri.queryParameters['next']);
        if (!loggedIn) return loginLocationFor(next);
        if (adminOnly && !isPublicMarketplaceLocation(next)) return const AdminRoute().location;
        return next;
      }
      if (!loggedIn && !authRoute && !publicMarketplace) {
        return loginLocationFor(state.uri.toString());
      }
      if (loggedIn && authRoute) {
        return adminOnly ? const AdminRoute().location : const HomeRoute().location;
      }
      if (adminRoute && !adminOnly) {
        return const HomeRoute().location;
      }
      if (adminOnly && !adminRoute && !publicMarketplace) {
        return const AdminRoute().location;
      }
      return null;
    },
    routes: $appRoutes,
  );
}

/// Pages for signed-out users: reachable without a session, and signed-in
/// users are sent home from them. Password recovery belongs here because the
/// user cannot sign in yet.
bool isSignedOutLocation(String matchedLocation) {
  return matchedLocation == loginPath ||
      matchedLocation == registerPath ||
      matchedLocation == forgotPasswordPath;
}

/// Documents anyone may read, signed in or not.
bool isPublicDocumentLocation(String matchedLocation) => matchedLocation == privacyPolicyPath;

bool isPublicMarketplaceLocation(String location) {
  final uri = Uri.tryParse(location);
  if (uri == null) return false;
  final segments = uri.pathSegments;
  return segments.length == 2 &&
      (segments.first == 'products' || segments.first == 'sellers') &&
      segments.last.isNotEmpty;
}

String loginLocationFor(String requestedLocation) =>
    LoginRoute(next: carriedNext(requestedLocation)).location;

String registerLocationFor(String? requestedLocation) =>
    RegisterRoute(next: carriedNext(requestedLocation)).location;

/// The `next` value to carry into another sign-in page: a safe location, or
/// null when the user should land on home.
String? carriedNext(String? requestedLocation) {
  final target = postLoginLocation(requestedLocation);
  return target == homePath ? null : target;
}

/// Opens the page a sign-in flow started from (the validated `next` query
/// value), or home. `next` is a location string by nature, so this is the one
/// place that navigates by location instead of a route class.
void continueAfterSignIn(BuildContext context, String? next) {
  GoRouter.of(context).go(postLoginLocation(next));
}

String postLoginLocation(String? requestedLocation) {
  if (requestedLocation == null || requestedLocation.isEmpty) return homePath;
  final uri = Uri.tryParse(requestedLocation);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return homePath;
  if (!requestedLocation.startsWith('/') || requestedLocation.startsWith('//')) {
    return homePath;
  }
  if (requestedLocation == loginPath ||
      requestedLocation == registerPath ||
      requestedLocation == splashPath) {
    return homePath;
  }
  return requestedLocation;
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
