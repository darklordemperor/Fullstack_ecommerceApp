import 'package:ecommerce_frontend/core/config/env_config.dart';
import 'package:flutter/foundation.dart';

abstract final class ApiConstants {
  static const connectTimeout = Duration(seconds: 4);
  static const transferTimeout = Duration(seconds: 20);

  /// Records per page for paged lists (orders, tickets, refunds, seller and
  /// admin lists); the API caps a page at 100.
  static const listPageSize = 20;
  static const _devMachineBaseUrl = 'http://192.168.68.72:8080/api/v1';

  static String get baseUrl {
    return candidateBaseUrls.first;
  }

  static String? _activeBaseUrl;

  /// The API base URL requests currently reach. Development builds fail over
  /// between candidate hosts; media paths resolve against the one that worked.
  static String get activeBaseUrl => _activeBaseUrl ?? baseUrl;

  static set activeBaseUrl(String value) => _activeBaseUrl = value;

  static List<String> get candidateBaseUrls {
    if (EnvConfig.configuredBaseUrl.isNotEmpty) {
      final configured = _withoutTrailingSlash(EnvConfig.configuredBaseUrl);
      if (EnvConfig.isProd &&
          (!configured.startsWith('https://') || configured.contains('.example.com'))) {
        throw StateError(
          'Production API_BASE_URL must be a real HTTPS endpoint, not a placeholder.',
        );
      }
      return [configured];
    }
    // Staging/prod builds must never fall back to developer-machine hosts.
    if (EnvConfig.current != AppEnvironment.dev) {
      throw StateError(
        'API_BASE_URL must be provided for ${EnvConfig.current.name} builds '
        '(use --dart-define-from-file=env/${EnvConfig.current.name}.json).',
      );
    }
    if (kIsWeb) return const ['http://localhost:8080/api/v1'];

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => const [
        'http://10.0.2.2:8080/api/v1',
        'http://127.0.0.1:8080/api/v1',
        _devMachineBaseUrl,
      ],
      _ => const ['http://localhost:8080/api/v1'],
    };
  }

  static const String iosSimulatorBaseUrl = 'http://localhost:8080/api/v1';

  static String _withoutTrailingSlash(String value) =>
      value.endsWith('/') ? value.substring(0, value.length - 1) : value;
}
