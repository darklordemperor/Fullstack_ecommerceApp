import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/quantity_discount.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_repository.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('product page parses variants, ratings, and pagination metadata', () {
    final page = ProductPageModel.fromJson({
      'items': [
        {
          'id': 'p1',
          'seller_id': 's1',
          'seller_name': 'Seller Shop',
          'name': 'T-shirt',
          'description': 'Cotton shirt',
          'price_satang': 59000,
          'stock': 5,
          'category': 'Fashion',
          'images': ['image'],
          'rating_average': 4.5,
          'rating_count': 8,
          'wishlist_count': 3,
          'unique_view_count': 12,
          'variants': [
            {
              'id': 'variant-1',
              'sku': 'SHIRT-L-BLK',
              'name': 'Large / Black',
              'options': {'size': 'L', 'color': 'Black'},
              'price_satang': 59000,
              'stock': 5,
              'active': true,
            },
          ],
        },
      ],
      'meta': {
        'page': 2,
        'limit': 20,
        'total': 21,
        'total_pages': 2,
        'has_next': false,
        'has_previous': true,
      },
    });

    expect(page.items.single.variants.single.sku, 'SHIRT-L-BLK');
    expect(page.items.single.variants.single.options['color'], 'Black');
    expect(page.items.single.ratingAverage, 4.5);
    expect(page.meta.page, 2);
    expect(page.meta.hasPrevious, isTrue);
  });

  test('refreshes cached product detail after seller updates a product', () async {
    final repository = _FakeProductRepository(
      const ProductModel(
        id: 'p1',
        sellerId: 's1',
        sellerName: 'Seller Shop',
        name: 'Old name',
        description: 'Old description',
        price: 50,
        stock: 3,
        category: 'Food',
        images: ['old-image'],
      ),
    );
    final container = ProviderContainer(
      overrides: [productRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    expect((await container.read(productDetailProvider('p1').future)).name, 'Old name');

    repository.product = const ProductModel(
      id: 'p1',
      sellerId: 's1',
      sellerName: 'Seller Shop',
      name: 'New name',
      description: 'New description',
      price: 55,
      stock: 4,
      category: 'Sports',
      images: ['new-image', 'second-image'],
    );

    container
      ..invalidate(productsProvider)
      ..invalidate(productDetailProvider('p1'));

    final updated = await container.read(productDetailProvider('p1').future);
    expect(updated.name, 'New name');
    expect(updated.images, ['new-image', 'second-image']);
    expect(repository.detailCalls, 2);
  });
}

class _FakeProductRepository implements ProductRepository {
  _FakeProductRepository(this.product);

  ProductModel product;
  int detailCalls = 0;

  @override
  Future<ProductModel> detail(String id) async {
    detailCalls++;
    return product;
  }

  @override
  Future<ProductPageModel> list({
    String? category,
    String? search,
    String? sort,
    double? minPrice,
    double? maxPrice,
    int? minRating,
    int? page,
    int? limit,
  }) => throw UnimplementedError();

  @override
  Future<ProductModel> create(Map<String, dynamic> body) => throw UnimplementedError();

  @override
  Future<ProductModel> update(String id, Map<String, dynamic> body) => throw UnimplementedError();

  @override
  Future<void> delete(String id) => throw UnimplementedError();

  @override
  Future<ProductModel> own(String id) => throw UnimplementedError();

  @override
  Future<ProductModel> copy(String id, {required String name}) => throw UnimplementedError();

  @override
  Future<int> changeMany(List<String> ids, {bool? hidden, String? category}) =>
      throw UnimplementedError();

  @override
  Future<void> setHidden(String id, {required bool hidden}) => throw UnimplementedError();

  @override
  Future<void> setQuantityDiscount(String id, QuantityDiscount? discount) async {}

  @override
  Future<void> schedule(String id, DateTime publishAt) => throw UnimplementedError();
}
