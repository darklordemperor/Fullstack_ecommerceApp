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
