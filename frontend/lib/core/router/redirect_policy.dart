import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';

/// The session facts the redirect depends on, and nothing else: the router
/// refreshes only when one of them changes.
final class RedirectSession {
  const RedirectSession({required this.bootstrapped, required this.signedIn, required this.admin});

  /// The stored session has been read (the splash screen is done).
  final bool bootstrapped;
  final bool signedIn;

  /// Admins work in the admin console; the shopping app is closed to them
  /// except for public marketplace links.
  final bool admin;
}

/// Where the router sends [session] when it asks for [location] (the full
/// requested URI) whose matched path is [matchedLocation]; null keeps the
/// page. Pure: the same inputs always give the same answer.
String? resolveRedirect(
  RedirectSession session, {
  required String matchedLocation,
  required Uri location,
}) {
  final splash = matchedLocation == splashPath;
  // Public pages open with or without a session: shared marketplace links
  // and the privacy policy (linked from registration).
  final publicPage =
      isPublicMarketplaceLocation(matchedLocation) || isPublicDocumentLocation(matchedLocation);
  final signedOutPage = isSignedOutLocation(matchedLocation);
  final adminPage = matchedLocation == adminPath;
  final admin = session.signedIn && session.admin;

  if (!session.bootstrapped) {
    if (splash || publicPage) return null;
    return SplashRoute(next: postLoginLocation(location.toString())).location;
  }
  if (splash) {
    final next = postLoginLocation(location.queryParameters['next']);
    if (!session.signedIn) return loginLocationFor(next);
    if (admin && !isPublicMarketplaceLocation(next)) return const AdminRoute().location;
    return next;
  }
  if (!session.signedIn && !signedOutPage && !publicPage) {
    return loginLocationFor(location.toString());
  }
  if (session.signedIn && signedOutPage) {
    return admin ? const AdminRoute().location : const HomeRoute().location;
  }
  if (adminPage && !admin) return const HomeRoute().location;
  if (admin && !adminPage && !publicPage) return const AdminRoute().location;
  return null;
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
