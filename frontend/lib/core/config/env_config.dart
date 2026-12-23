/// Build-time environment selection.
///
/// The environment is chosen per build with `--dart-define-from-file`:
///
/// ```bash
/// flutter run --dart-define-from-file=env/dev.json
/// flutter build apk --dart-define-from-file=env/prod.json
/// ```
///
/// Only `dev` may run without an explicit `API_BASE_URL`; staging and prod
/// builds fail fast at startup instead of silently talking to localhost.
enum AppEnvironment {
  dev,
  staging,
  prod;

  /// The environment a build names; anything unknown is a development build.
  static AppEnvironment named(String name) => switch (name) {
    'prod' || 'production' => prod,
    'staging' || 'test' || 'uat' => staging,
    _ => dev,
  };
}

abstract final class EnvConfig {
  static const _envName = String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  /// Explicit backend URL for this build. Required outside dev.
  static const configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Public website origin used for product and seller share links.
  static const configuredShareBaseUrl = String.fromEnvironment('APP_SHARE_BASE_URL');

  static AppEnvironment get current => .named(_envName);

  static bool get isProd => current == .prod;

  /// Label shown on the corner banner for non-production builds so testers
  /// always know which backend they are hitting.
  static String? get bannerLabel => switch (current) {
    .prod => null,
    .staging => 'STAGING',
    .dev => 'DEV',
  };
}
