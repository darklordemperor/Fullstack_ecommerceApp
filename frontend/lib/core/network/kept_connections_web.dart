import 'package:dio/dio.dart';

/// The browser looks after its own connections.
HttpClientAdapter keptConnections() => HttpClientAdapter();

bool isLostConnection(Object? _) => false;
