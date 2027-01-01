import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_paths.dart';
import 'package:ecommerce_frontend/core/network/http_status_codes.dart';
import 'package:ecommerce_frontend/core/network/offline_cache.dart';
import 'package:flutter/foundation.dart';

/// Whether [error] says nothing about the request itself: the API could not be
/// reached or is briefly unavailable. Never a reason to end a session.
bool isApiUnreachable(Object error) =>
    error is DioException &&
    switch (error.type) {
      .connectionTimeout || .sendTimeout || .receiveTimeout || .connectionError => true,
      _ => HttpStatusCodes.isServerError(error.response?.statusCode ?? 0),
    };

/// Keeps the last answers of the catalog, product and order pages and returns
/// them when the API cannot be reached.
class OfflineInterceptor extends Interceptor {
  OfflineInterceptor({
    required this.cache,
    required this.onLost,
    required this.onReached,
    required this.ignoredFlags,
    required this.checkFlag,
  });

  static const _sessionKey = 'offlineSession';
  static const _heldKey = 'heldAnswer';

  /// Only what the pages below show. Never add payments, codes or tokens.
  static final _readable = RegExp(
    r'^/(users/me|products(/[0-9a-f]{24}(/reviews|/related|/questions)?)?|orders(/[0-9a-f]{24})?|recommendations|flash-sales|categories|banners)$',
  );

  final OfflineCache cache;
  final void Function({bool keptAnswer}) onLost;
  final VoidCallback onReached;

  /// Requests with one of these flags are another interceptor's retries; that
  /// interceptor reports the outcome.
  final Set<String> ignoredFlags;
  final String checkFlag;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    options.extra.putIfAbsent(_sessionKey, () => cache.session);
    // A browser asks for changes itself.
    if (!kIsWeb && _isReadable(options)) await _askForChangesOnly(options);
    handler.next(options);
  }

  /// Tells the API which version of the answer is here already: an unchanged
  /// one is then confirmed without being sent again.
  Future<void> _askForChangesOnly(RequestOptions options) async {
    final held = await cache.readTagged(keyOf(options.path, options.queryParameters));
    if (held case (:final etag?, :final answer)) {
      options
        ..headers['If-None-Match'] = etag
        ..extra[_heldKey] = answer;
    }
  }

  /// The client's `validateStatus`: "not modified" is an answer, no failure.
  static bool isAnswer(int? status) =>
      status != null &&
      (status == HttpStatusCodes.notModified ||
          status >= HttpStatusCodes.ok && status < HttpStatusCodes.multipleChoices);

  @override
  Future<void> onResponse(Response<Object?> response, ResponseInterceptorHandler handler) async {
    onReached();
    final options = response.requestOptions;
    if (response.statusCode == HttpStatusCodes.notModified) {
      handler.next(
        Response<Object?>(
          requestOptions: options,
          statusCode: HttpStatusCodes.ok,
          headers: response.headers,
          data: options.extra[_heldKey],
        ),
      );
      return;
    }
    handler.next(response);
    if (options.path == '/auth/login') {
      // A new account starts empty, with the user the login returned.
      final data = response.data;
      await cache.clear();
      if (data case {'data': {'user': final Object user}}) {
        await cache.keep(keyOf(ApiPaths.me, const {}), {'data': user}, session: cache.session);
      }
      return;
    }
    if (_isReadable(options)) {
      await cache.keep(
        keyOf(options.path, options.queryParameters),
        response.data,
        etag: response.headers.value('etag'),
        session: options.extra[_sessionKey] as int? ?? cache.session,
      );
    }
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    if (ignoredFlags.any((flag) => options.extra[flag] == true)) {
      handler.next(err);
      return;
    }
    if (err.response != null) onReached();
    final noConnection = err.type == .connectionError || err.type == .connectionTimeout;
    if (!noConnection) {
      handler.next(err);
      return;
    }
    final answer = _isReadable(options)
        ? await cache.read(keyOf(options.path, options.queryParameters))
        : null;
    onLost(keptAnswer: answer != null);
    if (answer == null) {
      handler.next(err);
      return;
    }
    handler.resolve(
      Response<Object?>(requestOptions: options, statusCode: HttpStatusCodes.ok, data: answer),
    );
  }

  bool _isReadable(RequestOptions options) =>
      options.method == 'GET' &&
      options.extra[checkFlag] != true &&
      _readable.hasMatch(options.path);

  /// Names the kept answer to a GET of [path] with [query].
  static String keyOf(String path, Map<String, Object?> query) =>
      '$path?${[for (final entry in query.entries) '${entry.key}=${entry.value ?? ''}'].join('&')}';
}
