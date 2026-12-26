import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// How long a connection waits for its next request. Dio's own 3 seconds are
/// over before a page is read, and the next page then pays for a new
/// connection. It must stay below the server's `HTTP_IDLE_TIMEOUT_SECONDS`
/// (120) and the 60 seconds load balancers usually allow.
const keptConnectionTime = Duration(seconds: 30);

HttpClientAdapter keptConnections() =>
    IOHttpClientAdapter(createHttpClient: () => HttpClient()..idleTimeout = keptConnectionTime);

/// Broken pipe, aborted and reset, as Android, iOS and Windows number them.
const _lostConnectionCodes = {32, 103, 104, 53, 54, 10053, 10054};

/// Whether an established connection broke, rather than none being made.
bool isLostConnection(Object? error) => switch (error) {
  HttpException() => true,
  SocketException(:final osError?) => _lostConnectionCodes.contains(osError.errorCode),
  _ => false,
};
