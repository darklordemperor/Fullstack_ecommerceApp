import 'package:dio/dio.dart';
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
  static const _me = '/users/me';

  /// Only what the pages below show. Never add payments, codes or tokens.
  static final _readable = RegExp(
    r'^/(users/me|products(/[0-9a-f]{24}(/reviews|/related|/questions)?)?|orders(/[0-9a-f]{24})?|recommendations|flash-sales|categories)$',
  );

  final OfflineCache cache;
  final void Function({bool keptAnswer}) onLost;
  final VoidCallback onReached;

  /// Requests with one of these flags are another interceptor's retries; that
  /// interceptor reports the outcome.
  final Set<String> ignoredFlags;
  final String checkFlag;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra.putIfAbsent(_sessionKey, () => cache.session);
    handler.next(options);
  }

  @override
  Future<void> onResponse(Response<Object?> response, ResponseInterceptorHandler handler) async {
    onReached();
    handler.next(response);
    final options = response.requestOptions;
    if (options.path == '/auth/login') {
      // A new account starts empty, with the user the login returned.
      final data = response.data;
      await cache.clear();
      if (data case {'data': {'user': final Object user}}) {
        await cache.keep(_keyOf(_me, const {}), {'data': user}, session: cache.session);
      }
      return;
    }
    if (_isReadable(options)) {
      await cache.keep(
        _keyOf(options.path, options.queryParameters),
        response.data,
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
        ? await cache.read(_keyOf(options.path, options.queryParameters))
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

  static String _keyOf(String path, Map<String, Object?> query) =>
      '$path?${[for (final entry in query.entries) '${entry.key}=${entry.value ?? ''}'].join('&')}';
}
