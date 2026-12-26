import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/last_answers.dart';
import 'package:ecommerce_frontend/core/network/offline_cache.dart';
import 'package:ecommerce_frontend/core/network/offline_interceptor.dart';
import 'package:ecommerce_frontend/core/network/offline_store.dart';
import 'package:ecommerce_frontend/features/product/data/repositories/product_repository_impl.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The catalog request and the kept answer must agree on the query, or the
/// home page would never find the answer it kept.
void main() {
  test('the opening catalog finds the answer the catalog request kept', () async {
    final cache = OfflineCache(_NoStore());
    String? asked;
    final dio = Dio(BaseOptions(baseUrl: 'http://shop.test'))
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            asked = OfflineInterceptor.keyOf(options.path, options.queryParameters);
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: _answer));
          },
        ),
      );
    final container = ProviderContainer.test(
      overrides: [
        productRepositoryProvider.overrideWithValue(ProductRepositoryImpl(dio)),
        lastAnswersProvider.overrideWithValue(LastAnswers(cache)),
      ],
    );
    expect(await container.read(lastCatalogProvider.future), isNull);

    await container.read(productsProvider.future);
    await cache.keep(asked!, _answer, session: cache.session);
    container.invalidate(lastCatalogProvider);

    final last = await container.read(lastCatalogProvider.future);
    expect(last!.items.single.name, 'Lamp');
  });
}

const _answer = {
  'data': {
    'items': [
      {'id': 'lamp', 'name': 'Lamp'},
    ],
    'meta': {'page': 1, 'limit': 20, 'total': 1, 'total_pages': 1},
  },
};

class _NoStore extends Fake implements OfflineStore {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String text) async {}
}
