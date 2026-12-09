import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/media/image_upload.dart';
import 'package:ecommerce_frontend/core/media/media_url.dart';
import 'package:flutter_test/flutter_test.dart';

const _stored = '/media/images/product/0123456789abcdef0123456789abcdef.jpg';

void main() {
  group('resolveMediaUrl', () {
    setUp(() => ApiConstants.activeBaseUrl = 'http://10.0.2.2:18080/api/v1');

    test('API-relative media paths resolve against the active API origin', () {
      expect(resolveMediaUrl(_stored), 'http://10.0.2.2:18080$_stored');
    });

    test('small slots use the thumbnail of stored images only', () {
      expect(
        resolveMediaUrl(_stored, thumbnail: true),
        'http://10.0.2.2:18080/media/images/product/0123456789abcdef0123456789abcdef-thumb.jpg',
      );
      const cdn = 'https://cdn.example.test/images/profile/0123456789abcdef0123456789abcdef.jpg';
      expect(
        resolveMediaUrl(cdn, thumbnail: true),
        'https://cdn.example.test/images/profile/0123456789abcdef0123456789abcdef-thumb.jpg',
      );
      // Arbitrary external pictures have no thumbnail sibling.
      const external = 'https://example.test/images/product/photo.jpg';
      expect(resolveMediaUrl(external, thumbnail: true), external);
      const review = '/media/images/review/0123456789abcdef0123456789abcdef.jpg';
      expect(
        resolveMediaUrl(review, thumbnail: true),
        endsWith('/review/0123456789abcdef0123456789abcdef-thumb.jpg'),
      );
    });

    test('other references pass through unchanged', () {
      const inline = 'data:image/jpeg;base64,AQID';
      expect(resolveMediaUrl(inline), inline);
      expect(resolveMediaUrl('https://example.test/a.png'), 'https://example.test/a.png');
    });
  });

  test('uploads are sent as multipart files to the image endpoints', () async {
    final adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter;
    final repository = DioImageUploadRepository(dio);

    final product = await repository.uploadProductImage(Uint8List.fromList([9, 8, 7]), 'lamp.png');
    await repository.uploadProfileImage(Uint8List.fromList([1]), 'me.jpg');
    await repository.uploadReviewPhoto('p1', Uint8List.fromList([2]), 'mug.jpg');

    expect(adapter.paths, [
      '/api/v1/seller/images',
      '/api/v1/users/me/profile-image',
      '/api/v1/products/p1/reviews/photos',
    ]);
    expect(adapter.contentTypes.first, startsWith('multipart/form-data'));
    expect(adapter.bodies.first, contains('filename="lamp.png"'));
    expect(adapter.bodies.first, isNot(contains('base64')));
    expect(product.url, _stored);
    expect(product.thumbnailUrl, endsWith('-thumb.jpg'));
    expect(product.width, 1600);
  });
}

class _RecordingAdapter implements HttpClientAdapter {
  final paths = <String>[];
  final contentTypes = <String>[];
  final bodies = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.uri.path);
    contentTypes.add(options.contentType ?? options.headers['content-type'].toString());
    final chunks = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        chunks.addAll(chunk);
      }
    }
    bodies.add(latin1.decode(chunks));
    return ResponseBody.fromString(
      jsonEncode({
        'data': {
          'url': _stored,
          'thumbnail_url': _stored.replaceFirst('.jpg', '-thumb.jpg'),
          'width': 1600,
          'height': 800,
        },
        'message': 'image uploaded',
      }),
      201,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
