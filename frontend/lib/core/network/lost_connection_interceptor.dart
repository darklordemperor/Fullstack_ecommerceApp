import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/kept_connections.dart';

/// Repeats a read once when the connection kept for it turns out to be dead:
/// the phone changed networks, or the server closed it meanwhile. Only reads,
/// because a write may have arrived before the connection broke.
class LostConnectionInterceptor extends Interceptor {
  LostConnectionInterceptor(this._dio);

  static const repeatedFlag = 'lostConnectionRepeated';

  final Dio _dio;

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    if (options.method != 'GET' ||
        options.extra[repeatedFlag] == true ||
        !isLostConnection(err.error)) {
      handler.next(err);
      return;
    }
    try {
      final repeated = options.copyWith(extra: {...options.extra, repeatedFlag: true});
      handler.resolve(await _dio.fetch<Object?>(repeated));
    } on DioException catch (failure) {
      // Reported for the request as it was asked, so that the interceptors
      // after this one can still answer it.
      handler.next(failure.copyWith(requestOptions: options));
    }
  }
}
