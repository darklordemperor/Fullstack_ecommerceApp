# Can a guest open a shared product?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client behavior

A customer follows a product or seller link before signing in.

```mermaid
flowchart TD
    A["Incoming location"] --> B["Session redirect policy"]
    B --> C["Public page or sign-in"]
    B -->|Guest on protected page| D["Redirect to login"]
```

## Follow the implementation

GoRouter combines generated typed routes with a policy refreshed from session state. The privacy document is also public.

[app_router.dart · L23–31](../../frontend/lib/core/router/app_router.dart#L23-L31)

```dart
  initialLocation: const SplashRoute().location,
  refreshListenable: RouterRefresh(ref),
  redirect: (context, state) => resolveRedirect(
    _sessionFor(ref.read(authProvider)),
    matchedLocation: state.matchedLocation,
    location: state.uri,
  ),
  routes: $appRoutes,
);
```

## Outcome and limits

A public product API does not open the Flutter home tab to guests. Protected destinations can first show splash during session restoration and then route to login.

[redirect_policy.dart · L25–36](../../frontend/lib/core/router/redirect_policy.dart#L25-L36)

```dart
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
```

## Check it

Run `flutter test --no-pub test/app_router_test.dart` in frontend. Compare a shared detail URL with home while signed out.

[Read the local tests](../../frontend/test/app_router_test.dart) for the scope of the assertions.

Related · [Can any signed-in user edit a shop?](permissions.md)

---

Previous · [Why is there an inbox item but no phone alert?](push.md)

Next · [What if several app requests expire together?](dio.md)
