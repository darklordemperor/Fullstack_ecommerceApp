import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/features/push/data/repositories/push_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'data': null, 'message': 'ok'}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('the app registers its Firebase Installation ID as kind fid', () async {
    final adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter;

    await PushRepositoryImpl(dio).registerToken('fid-123');
    await PushRepositoryImpl(dio).deleteToken('fid:with/slash');

    expect(adapter.requests.first.method, 'PUT');
    expect(adapter.requests.first.uri.path, '/api/v1/users/me/push-tokens');
    expect(adapter.requests.first.data, {
      'token': 'fid-123',
      'platform': PushRepositoryImpl.platform,
      'kind': 'fid',
    });
    expect(adapter.requests.last.method, 'DELETE');
    expect(adapter.requests.last.uri.path, '/api/v1/users/me/push-tokens/fid%3Awith%2Fslash');
  });
}
