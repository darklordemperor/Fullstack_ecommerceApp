import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/media/image_upload.dart';
import 'package:ecommerce_frontend/core/media/media_url.dart';
import 'package:ecommerce_frontend/core/network/active_api_base_url.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _api = 'http://10.0.2.2:18080/api/v1';
const _stored = '/media/images/product/0123456789abcdef0123456789abcdef.jpg';

void main() {
  _mediaFollowsFailover();
  group('resolveMediaUrl', () {
    test('API-relative media paths resolve against the active API origin', () {
      expect(resolveMediaUrl(_stored, apiBaseUrl: _api), 'http://10.0.2.2:18080$_stored');
    });

    test('small slots use the thumbnail of stored images only', () {
      expect(
        resolveMediaUrl(_stored, apiBaseUrl: _api, thumbnail: true),
        'http://10.0.2.2:18080/media/images/product/0123456789abcdef0123456789abcdef-thumb.jpg',
      );
      const cdn = 'https://cdn.example.test/images/profile/0123456789abcdef0123456789abcdef.jpg';
      expect(
        resolveMediaUrl(cdn, apiBaseUrl: _api, thumbnail: true),
        'https://cdn.example.test/images/profile/0123456789abcdef0123456789abcdef-thumb.jpg',
      );
      // Arbitrary external pictures have no thumbnail sibling.
      const external = 'https://example.test/images/product/photo.jpg';
      expect(resolveMediaUrl(external, apiBaseUrl: _api, thumbnail: true), external);
      const review = '/media/images/review/0123456789abcdef0123456789abcdef.jpg';
      expect(
        resolveMediaUrl(review, apiBaseUrl: _api, thumbnail: true),
        endsWith('/review/0123456789abcdef0123456789abcdef-thumb.jpg'),
      );
    });

    test('other references pass through unchanged', () {
      const inline = 'data:image/jpeg;base64,AQID';
      expect(resolveMediaUrl(inline, apiBaseUrl: _api), inline);
      expect(
        resolveMediaUrl('https://example.test/a.png', apiBaseUrl: _api),
        'https://example.test/a.png',
      );
    });
  });

  test('uploads are sent as multipart files to the image endpoints', () async {
    final adapter = _RecordingAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://api.test/api/v1'))..httpClientAdapter = adapter;
    final repository = DioImageUploadRepository(dio);

    final product = await repository.uploadProductImage(.fromList([9, 8, 7]), 'lamp.png');
    await repository.uploadProfileImage(.fromList([1]), 'me.jpg');
    await repository.uploadReviewPhoto('p1', .fromList([2]), 'mug.jpg');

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
    return .fromString(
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

void _mediaFollowsFailover() {
  testWidgets('a card loads the small copy, a gallery no more than the screen shows', (
    tester,
  ) async {
    Future<CachedNetworkImage> shown(AppImageDetail detail) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: AppProductImage(image: _stored, detail: detail),
          ),
        ),
      );
      return tester.widget(find.byType(CachedNetworkImage).first);
    }

    final card = await shown(.thumbnail);
    expect(card.imageUrl, endsWith('-thumb.jpg'));
    expect(card.placeholder, isNull);

    final gallery = await shown(.screen);
    expect(gallery.imageUrl, endsWith(_stored));
    expect(gallery.memCacheWidth, tester.view.physicalSize.width.round());
    // Until it arrives, the small copy from the card stands in.
    expect(find.byType(CachedNetworkImage), findsNWidgets(2));

    final zoomed = await shown(.full);
    expect(zoomed.imageUrl, endsWith(_stored));
    expect(zoomed.memCacheWidth, isNull);
  });

  testWidgets('product images follow the API host a failover switched to', (tester) async {
    final container = ProviderContainer.test();
    container.read(activeApiBaseUrlProvider.notifier).set(_api);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AppProductImage(image: _stored, width: 300, height: 300)),
      ),
    );
    String shown() =>
        tester.widget<CachedNetworkImage>(find.byType(CachedNetworkImage).first).imageUrl;
    expect(shown(), 'http://10.0.2.2:18080$_stored');

    container.read(activeApiBaseUrlProvider.notifier).set('http://127.0.0.1:8080/api/v1');
    await tester.pump();
    expect(shown(), 'http://127.0.0.1:8080$_stored');
  });
}
