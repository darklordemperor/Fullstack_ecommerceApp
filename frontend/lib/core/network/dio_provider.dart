import 'dart:async';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/device/device_name.dart';
import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/network/active_api_base_url.dart';
import 'package:ecommerce_frontend/core/network/http_status_codes.dart';
import 'package:ecommerce_frontend/core/network/kept_connections.dart';
import 'package:ecommerce_frontend/core/network/lost_connection_interceptor.dart';
import 'package:ecommerce_frontend/core/network/offline_cache.dart';
import 'package:ecommerce_frontend/core/network/offline_interceptor.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/network/trace_context.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/storage/session_token_datasource.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dio_provider.g.dart';

/// Unwraps the `{"data": ...}` envelope every backend endpoint responds with.
T apiPayload<T>(Response<Object?> response) => (response.data as Map<String, dynamic>)['data'] as T;

/// Query parameters asking a paged list endpoint for one page, filtered by
/// [search] on endpoints that accept one (a blank search is not sent).
Map<String, Object> listPageQuery(int page, {String search = ''}) => {
  'page': page,
  'limit': ApiConstants.listPageSize,
  if (search.trim().isNotEmpty) 'search': search.trim(),
};

/// Reads a paged list response: the page's items in `data` and `meta`
/// beside it. A response without `meta` (an older API) is one complete page.
PagedList<T> apiPagedList<T>(
  Response<Object?> response,
  T Function(Map<String, dynamic> json) fromJson,
) {
  final body = response.data as Map<String, dynamic>;
  final items = (body['data'] as List<dynamic>? ?? const <dynamic>[])
      .map((item) => fromJson(.from(item as Map)))
      .toList(growable: false);
  final meta = body['meta'];
  if (meta is! Map) return PagedList(items, total: items.length);
  return PagedList(
    items,
    page: (meta['page'] as num?)?.toInt() ?? 1,
    hasMore: meta['has_next'] == true,
    total: (meta['total'] as num?)?.toInt() ?? items.length,
  );
}

/// Reads a paged list nested as `{ "data": { "items": [...], "meta": {...} } }`,
/// the shape of the admin support and refund queues.
PagedList<T> apiNestedPagedList<T>(
  Response<Object?> response,
  T Function(Map<String, dynamic> json) fromJson,
) {
  final body = response.data as Map<String, dynamic>;
  final data = body['data'];
  final nested = data is Map ? Map<String, dynamic>.from(data) : const <String, dynamic>{};
  return apiPagedList(
    Response<Object?>(
      requestOptions: response.requestOptions,
      data: <String, Object?>{'data': nested['items'], 'meta': nested['meta']},
    ),
    fromJson,
  );
}

/// Shared HTTP client. Repositories receive this instance through their
/// constructors, so the network layer can be mocked in tests and swapped per
/// environment.
@Riverpod(keepAlive: true)
Dio dio(Ref ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: ApiConstants.connectTimeout,
      sendTimeout: ApiConstants.transferTimeout,
      receiveTimeout: ApiConstants.transferTimeout,
      validateStatus: OfflineInterceptor.isAnswer,
    ),
  );
  dio.httpClientAdapter = keptConnections();
  dio.interceptors.add(LanguageInterceptor(() => ref.read(appSettingsProvider).languageCode));
  Future<String?> readDeviceName() => ref.read(deviceNameProvider.future);
  dio.interceptors.add(DeviceNameInterceptor(readDeviceName));
  dio.interceptors.add(
    AuthTokenInterceptor(
      tokens: ref.read(sessionTokenDatasourceProvider),
      dio: dio,
      deviceName: readDeviceName,
      // Read lazily inside the callback: the auth notifier depends on this
      // provider, so reading it while building would create a dependency cycle.
      onUnauthorized: () => ref.read(authProvider.notifier).handleUnauthorized(),
    ),
  );
  dio.interceptors.add(LostConnectionInterceptor(dio));
  if (ApiConstants.candidateBaseUrls.length > 1) {
    dio.interceptors.add(
      BaseUrlFailoverInterceptor(
        dio,
        onBaseUrlChanged: (url) => ref.read(activeApiBaseUrlProvider.notifier).set(url),
      ),
    );
  }
  dio.interceptors.add(
    OfflineInterceptor(
      cache: ref.read(offlineCacheProvider),
      // Read lazily: the status checks the connection through this client.
      onLost: ({keptAnswer = false}) =>
          ref.read(offlineProvider.notifier).lost(keptAnswer: keptAnswer),
      onReached: () => ref.read(offlineProvider.notifier).reached(),
      ignoredFlags: const {
        BaseUrlFailoverInterceptor.retriedFlag,
        LostConnectionInterceptor.repeatedFlag,
      },
      checkFlag: Offline.checkFlag,
    ),
  );
  // Keep this last so auth refresh and development failover get a chance to
  // recover before telemetry records the final user-visible outcome.
  dio.interceptors.add(ObservabilityInterceptor());
  return dio;
}

/// Tells the API the app's language: an order's emails are written in the
/// language it was placed in.
class LanguageInterceptor extends Interceptor {
  LanguageInterceptor(this._language);

  final String Function() _language;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['Accept-Language'] = _language();
    handler.next(options);
  }
}

/// Names the device on the requests that start a session, for the user's list
/// of signed-in devices.
class DeviceNameInterceptor extends Interceptor {
  DeviceNameInterceptor(this._deviceName);

  static const header = 'X-Device-Name';
  static const _startsSession = {'/auth/login', '/auth/refresh', '/users/me/password'};
  static final _unsafe = RegExp(r'[^\x20-\x7e]');

  final Future<String?> Function() _deviceName;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (_startsSession.contains(options.path)) {
      // Headers carry plain ASCII only.
      final name = (await _deviceName())?.replaceAll(_unsafe, '').trim() ?? '';
      if (name.isNotEmpty) options.headers[header] = name;
    }
    handler.next(options);
  }
}

class ObservabilityInterceptor extends Interceptor {
  static const _startedAtKey = 'telemetryStartedAt';
  static final _idLikeSegment = RegExp(
    r'^(?:[0-9a-f]{24}|[0-9a-f-]{36}|[0-9]+)$',
    caseSensitive: false,
  );

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final existingParent = options.headers[TraceHeaders.traceParent];
    final trace = TraceContext.create();
    if (!TraceContext.isValidTraceParent(existingParent)) {
      options.headers[TraceHeaders.traceParent] = trace.traceParent;
    }
    final existingRequestId = options.headers[TraceHeaders.requestId];
    if (!TraceContext.isValidRequestId(existingRequestId)) {
      options.headers[TraceHeaders.requestId] = trace.requestId;
    }
    options.extra.putIfAbsent(_startedAtKey, () => DateTimeX.nowMicros());
    handler.next(options);
  }

  @override
  void onResponse(Response<Object?> response, ResponseInterceptorHandler handler) {
    _record(response.requestOptions, statusCode: response.statusCode ?? 0, response: response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final statusCode = err.response?.statusCode ?? 0;
    _record(err.requestOptions, statusCode: statusCode, response: err.response, error: err);
    handler.next(err);
  }

  void _record(
    RequestOptions options, {
    required int statusCode,
    Response<Object?>? response,
    DioException? error,
  }) {
    final startedAt = options.extra[_startedAtKey] as int? ?? DateTimeX.nowMicros();
    final durationMilliseconds = (DateTimeX.nowMicros() - startedAt) ~/ 1000;
    final successful = HttpStatusCodes.isSuccess(statusCode);
    final route = _normalizedRoute(options.uri);
    unawaited(
      PerformanceLog.httpRequest(
        method: options.method,
        route: route,
        statusCode: statusCode,
        durationMilliseconds: durationMilliseconds,
        successful: successful,
      ),
    );

    if (statusCode != HttpStatusCodes.none && !HttpStatusCodes.isServerError(statusCode)) return;

    final requestId =
        response?.headers.value(TraceHeaders.requestId) ??
        options.headers[TraceHeaders.requestId]?.toString();
    final traceId =
        response?.headers.value(TraceHeaders.traceId) ??
        TraceContext.traceIdFromTraceParent(options.headers[TraceHeaders.traceParent]);
    final information = <String, Object?>{
      'method': options.method,
      'route': route,
      'status_code': statusCode,
      'request_id': requestId,
      'trace_id': traceId,
    };
    unawaited(
      AnalyticsLog.event(
        'api_request_failed',
        parameters: {'method': options.method, 'route': route, 'status_code': statusCode},
      ),
    );
    Crash.error(
      StateError('API request failed: ${options.method} $route ($statusCode)'),
      error?.stackTrace ?? .current,
      reason: 'api_request_failed',
      information: information,
    );
  }

  String _normalizedRoute(Uri uri) {
    final segments = uri.pathSegments.map(
      (segment) => _idLikeSegment.hasMatch(segment) ? ':id' : segment,
    );
    return '/${segments.join('/')}';
  }
}

enum _RefreshOutcome { refreshed, refused, unanswered }

/// Attaches the bearer access token to every request and, on a 401, transparently
/// refreshes the session and retries once.
///
/// The refresh call goes through a bare Dio (no interceptors) so it neither
/// attaches the stale token nor recurses into this handler. Concurrent 401s
/// share a single in-flight refresh. If refresh is impossible or fails, the auth
/// layer is notified so the router redirects to login — navigation stays out of
/// here on purpose.
class AuthTokenInterceptor extends Interceptor {
  AuthTokenInterceptor({
    required this.tokens,
    required this.onUnauthorized,
    required this._dio,
    this._deviceName,
  });

  final SessionTokenDatasource tokens;
  final VoidCallback onUnauthorized;
  final Dio _dio;
  final Future<String?> Function()? _deviceName;

  static const _retriedFlag = 'authRetried';

  Future<_RefreshOutcome>? _refreshing;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await tokens.readToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final isUnauthorized = err.response?.statusCode == HttpStatusCodes.unauthorized;
    final isAuthCall = err.requestOptions.path.contains('/auth/');
    final alreadyRetried = err.requestOptions.extra[_retriedFlag] == true;
    if (!isUnauthorized || isAuthCall || alreadyRetried) {
      handler.next(err);
      return;
    }

    final outcome = await _refreshOnce();
    if (outcome != .refreshed) {
      // No answer to the refresh is no refusal: the session stays.
      if (outcome == .refused) onUnauthorized();
      handler.next(err);
      return;
    }

    try {
      final token = await tokens.readToken();
      // Signed out while the refresh ran: keep the original 401.
      if (token == null) {
        handler.next(err);
        return;
      }
      final options = err.requestOptions
        ..headers['Authorization'] = 'Bearer $token'
        ..extra[_retriedFlag] = true;
      handler.resolve(await _dio.fetch<Object?>(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  /// Refreshes the token pair, collapsing concurrent callers onto one request.
  Future<_RefreshOutcome> _refreshOnce() => _refreshing ??= _refreshAndRelease();

  Future<_RefreshOutcome> _refreshAndRelease() async {
    try {
      return await _performRefresh();
    } finally {
      _refreshing = null;
    }
  }

  Future<_RefreshOutcome> _performRefresh() async {
    final refreshToken = await tokens.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return .refused;
    final client = Dio(
      BaseOptions(
        baseUrl: _dio.options.baseUrl,
        connectTimeout: _dio.options.connectTimeout,
        receiveTimeout: _dio.options.receiveTimeout,
      ),
    );
    if (_deviceName case final deviceName?) {
      client.interceptors.add(DeviceNameInterceptor(deviceName));
    }
    client.interceptors.add(ObservabilityInterceptor());
    try {
      final response = await client.post<Object?>(
        '/auth/refresh',
        data: {'refresh_token': refreshToken},
      );
      final data = apiPayload<Map<String, dynamic>>(response);
      await tokens.saveTokens(
        data['token'] as String,
        refreshToken: data['refresh_token'] as String,
      );
      return .refreshed;
    } on DioException catch (error) {
      return isApiUnreachable(error) ? .unanswered : .refused;
    } finally {
      client.close();
    }
  }
}

/// Development-only convenience: when no `--dart-define=API_BASE_URL` is set,
/// connectivity failures are retried against the other candidate hosts
/// (emulator loopback, localhost, dev machine LAN IP) so the app can find the
/// local backend. Production builds configure a single URL, which disables
/// this interceptor entirely.
class BaseUrlFailoverInterceptor extends Interceptor {
  BaseUrlFailoverInterceptor(this._dio, {required this.onBaseUrlChanged})
    : _candidates = ApiConstants.candidateBaseUrls;

  /// Told the host that answered after a failover, so media paths follow it.
  final ValueChanged<String> onBaseUrlChanged;

  static const retriedFlag = 'baseUrlFailoverRetried';

  final Dio _dio;
  final List<String> _candidates;
  int _activeIndex = 0;

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    // Requests issued by this interceptor must not fan out recursively.
    if (!_isConnectivityError(err) || err.requestOptions.extra[retriedFlag] == true) {
      handler.next(err);
      return;
    }
    final previousBaseUrl = _dio.options.baseUrl;
    for (int attempts = 1; attempts < _candidates.length; attempts++) {
      _activeIndex = (_activeIndex + 1) % _candidates.length;
      final nextBaseUrl = _candidates[_activeIndex];
      if (nextBaseUrl != previousBaseUrl) {
        // Other requests keep the address they have until this one answered.
        try {
          final response = await _dio.fetch<Object?>(
            err.requestOptions.copyWith(
              baseUrl: nextBaseUrl,
              extra: {...err.requestOptions.extra, retriedFlag: true},
            ),
          );
          _dio.options.baseUrl = nextBaseUrl;
          onBaseUrlChanged(nextBaseUrl);
          handler.resolve(response);
          return;
        } on DioException catch (nextError) {
          if (!_isConnectivityError(nextError)) {
            _dio.options.baseUrl = nextBaseUrl;
            handler.next(nextError);
            return;
          }
        }
      }
    }
    handler.next(err);
  }

  bool _isConnectivityError(DioException error) => switch (error.type) {
    .connectionTimeout || .sendTimeout || .receiveTimeout || .connectionError => true,
    _ => false,
  };
}
