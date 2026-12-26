/// API paths for the signed-in user's own resources, relative to the base
/// URL, kept in one owner so repositories and tests agree on them.
abstract final class ApiPaths {
  static const addresses = '/users/me/addresses';
  static const badges = '/users/me/badges';
  static const savedVouchers = '/users/me/vouchers';
  static const consents = '/users/me/consents';
  static const pushTokens = '/users/me/push-tokens';
  static const notificationPreferences = '/users/me/notification-preferences';
}
