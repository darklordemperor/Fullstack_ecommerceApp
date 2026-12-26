/// API paths for the signed-in user's own resources, relative to the base
/// URL, kept in one owner so repositories and tests agree on them.
abstract final class ApiPaths {
  /// Asks a product list for cards: no descriptions, variants or photos after
  /// the first. Lists only show cards; the product page loads the rest.
  static const cards = {'view': 'card'};

  static const products = '/products';
  static const me = '/users/me';
  static const addresses = '/users/me/addresses';
  static const badges = '/users/me/badges';
  static const savedVouchers = '/users/me/vouchers';
  static const consents = '/users/me/consents';
  static const pushTokens = '/users/me/push-tokens';
  static const notificationPreferences = '/users/me/notification-preferences';
}
