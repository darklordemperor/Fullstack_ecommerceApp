import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/kept_connections_io.dart';
import 'package:ecommerce_frontend/core/network/lost_connection_interceptor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ServerSocket server;
  late StreamSubscription<Socket> serving;
  late Dio dio;
  late int requests;
  late int broken;

  /// Breaks the first [broken] connections once their request has arrived.
  Future<void> answer(Socket socket) async {
    await socket.first;
    requests++;
    if (requests <= broken) {
      socket.destroy();
      return;
    }
    socket.write('HTTP/1.1 200 OK\r\ncontent-length: 2\r\nconnection: close\r\n\r\nok');
    await socket.close();
  }

  setUp(() async {
    requests = 0;
    broken = 1;
    server = await .bind(InternetAddress.loopbackIPv4, 0);
    serving = server.listen(answer);
    dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'))
      ..httpClientAdapter = keptConnections();
    dio.interceptors.add(LostConnectionInterceptor(dio));
  });

  tearDown(() async {
    dio.close(force: true);
    await serving.cancel();
    await server.close();
  });

  test('a read is repeated when its connection broke', () async {
    final answer = await dio.get<String>('/products');
    expect(answer.data, 'ok');
    expect(requests, 2);
  });

  test('it is repeated only once', () async {
    broken = 9;
    await expectLater(dio.get<String>('/products'), throwsA(isA<DioException>()));
    expect(requests, 2);
  });

  test('a write is never repeated', () async {
    await expectLater(dio.post<String>('/cart/checkout'), throwsA(isA<DioException>()));
    expect(requests, 1);
  });
}
