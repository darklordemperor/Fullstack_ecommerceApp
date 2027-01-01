import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/buy_again.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/domain/repositories/cart_repository.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/checkout/data/payment_presenter.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/checkout_result.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/payment_session.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/checkout_flow_provider.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/tab_badges_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/responsive_fixtures.dart';

void main() {
  ProviderContainer containerWith(CartRepository repository) {
    final container = ProviderContainer(
      overrides: [
        cartRepositoryProvider.overrideWithValue(repository),
        tabBadgesProvider.overrideWith(TabBadgesStub.new),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('quantity update applies optimistically and keeps the server result', () async {
    final container = containerWith(_FakeCartRepository());
    await container.read(cartProvider.future);

    await container.read(cartProvider.notifier).updateQuantity('p1', 5);

    final cart = container.read(cartProvider).requireValue;
    expect(cart.items.single.quantity, 5);
  });

  test('failed quantity update rolls back to the previous cart', () async {
    final repository = _FakeCartRepository()..failMutations = true;
    final container = containerWith(repository);
    await container.read(cartProvider.future);

    await expectLater(
      container.read(cartProvider.notifier).updateQuantity('p1', 5),
      throwsA(isA<DioException>()),
    );

    final cart = container.read(cartProvider).requireValue;
    expect(cart.items.single.quantity, 1, reason: 'optimistic change undone');
  });

  test('removing an item drops it from state', () async {
    final container = containerWith(_FakeCartRepository());
    await container.read(cartProvider.future);

    await container.read(cartProvider.notifier).remove('p1');

    expect(container.read(cartProvider).requireValue.items, isEmpty);
  });

  test('checkout retry reuses its idempotency key', () async {
    final repository = _FakeCartRepository()..failMutations = true;
    final container = containerWith(repository);
    await container.read(cartProvider.future);

    await expectLater(
      container.read(cartProvider.notifier).checkout(const [CartLineSelection(productId: 'p1')]),
      throwsA(isA<DioException>()),
    );
    repository.failMutations = false;
    final result = await container.read(cartProvider.notifier).checkout(const [
      CartLineSelection(productId: 'p1'),
    ]);

    expect(repository.checkoutKeys, hasLength(2));
    expect(repository.checkoutKeys[0], repository.checkoutKeys[1]);
    expect(repository.checkoutKeys.first.length, greaterThanOrEqualTo(16));
    expect(repository.confirmedPaymentReferences, ['mock_pi_test']);
    expect(result?.checkoutId, 'checkout-1');
    expect(result?.orderIds, ['order-1']);
  });

  test('checkout passes independently validated coupon slots', () async {
    final repository = _FakeCartRepository();
    final container = containerWith(repository);
    await container.read(cartProvider.future);

    await container
        .read(cartProvider.notifier)
        .checkout(
          const [CartLineSelection(productId: 'p1')],
          sellerCouponCode: 'SHOP10',
          platformCouponCode: 'SAVE10',
        );

    expect(repository.sellerCouponCode, 'SHOP10');
    expect(repository.platformCouponCode, 'SAVE10');
  });

  test('a cancelled earlier checkout is replaced by a new one', () async {
    final repository = _FakeCartRepository()..closedKeys = 1;
    final container = containerWith(repository);
    await container.read(cartProvider.future);

    final result = await container.read(cartProvider.notifier).checkout(const [
      CartLineSelection(productId: 'p1'),
    ]);

    expect(repository.checkoutKeys.toSet(), hasLength(2));
    expect(result?.orderIds, ['order-1']);
    expect(repository.confirmedPaymentReferences, ['mock_pi_test']);
  });

  test('a retry of a checkout that was paid meanwhile does not pay again', () async {
    final repository = _FakeCartRepository()..paymentStatus = 'paid';
    final container = containerWith(repository);
    await container.read(cartProvider.future);

    final result = await container.read(cartProvider.notifier).checkout(const [
      CartLineSelection(productId: 'p1'),
    ]);

    expect(result?.orderIds, ['order-1']);
    expect(repository.confirmedPaymentReferences, isEmpty);
  });

  test('an order paid from its own page frees the same purchase for a new order', () async {
    final repository = _FakeCartRepository()..failConfirm = true;
    final container = containerWith(repository);
    await container.read(cartProvider.future);
    final notifier = container.read(cartProvider.notifier);
    const lines = [CartLineSelection(productId: 'p1')];

    await expectLater(notifier.checkout(lines), throwsA(isA<CheckoutAttemptException>()));
    await expectLater(notifier.checkout(lines), throwsA(isA<CheckoutAttemptException>()));
    expect(repository.checkoutKeys.toSet(), hasLength(1), reason: 'still unpaid: same checkout');
    notifier.orderSettled('order-1');
    repository.failConfirm = false;
    await notifier.checkout(lines);

    expect(repository.checkoutKeys.toSet(), hasLength(2));
  });

  test('checkout sends the chosen address and retries with a new key after changing it', () async {
    final repository = _FakeCartRepository()..failMutations = true;
    final container = containerWith(repository);
    await container.read(cartProvider.future);
    final notifier = container.read(cartProvider.notifier);
    const lines = [CartLineSelection(productId: 'p1')];

    await expectLater(notifier.checkout(lines, addressId: 'home'), throwsA(isA<DioException>()));
    await expectLater(notifier.checkout(lines, addressId: 'office'), throwsA(isA<DioException>()));
    repository.failMutations = false;
    await notifier.checkout(lines, addressId: 'office');

    expect(repository.addressIds, ['home', 'office', 'office']);
    expect(
      repository.checkoutKeys[0],
      isNot(repository.checkoutKeys[1]),
      reason: 'the API rejects reusing a key with another address',
    );
    expect(
      repository.checkoutKeys[1],
      repository.checkoutKeys[2],
      reason: 'a retry to the same address replays the same checkout',
    );
  });

  test('checkout flow exposes created order IDs for detail navigation', () async {
    final container = containerWith(_FakeCartRepository());
    await container.read(cartProvider.future);

    await container.read(checkoutFlowProvider.notifier).checkout(const [
      CartLineSelection(productId: 'p1'),
    ]);

    final flow = container.read(checkoutFlowProvider);
    expect(flow.successSerial, 1);
    expect(flow.checkoutId, 'checkout-1');
    expect(flow.orderIds, ['order-1']);
  });

  test('payment failure keeps created order IDs available for reconciliation', () async {
    final repository = _FakeCartRepository();
    final container = ProviderContainer(
      overrides: [
        cartRepositoryProvider.overrideWithValue(repository),
        paymentPresenterProvider.overrideWithValue(const _FailingPaymentPresenter()),
        tabBadgesProvider.overrideWith(TabBadgesStub.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(cartProvider.future);

    await container.read(checkoutFlowProvider.notifier).checkout(const [
      CartLineSelection(productId: 'p1'),
    ]);

    final flow = container.read(checkoutFlowProvider);
    expect(flow.successSerial, 0);
    expect(flow.errorSerial, 1);
    expect(flow.checkoutId, 'checkout-1');
    expect(flow.orderIds, ['order-1']);
  });

  test('session epoch reloads the cart for the next account', () async {
    final repository = _FakeCartRepository();
    final container = containerWith(repository);

    await container.read(cartProvider.future);
    expect(repository.getCalls, 1);

    container.read(sessionEpochProvider.notifier).advance();
    await container.read(cartProvider.future);

    expect(repository.getCalls, 2);
  });

  test('variant cart lines can be selected independently', () {
    final cart = CartModel.fromJson({
      'id': 'cart1',
      'items': [
        {
          'product_id': 'p1',
          'variant_id': 'small',
          'name': 'T-shirt',
          'price_satang': 50000,
          'quantity': 1,
        },
        {
          'product_id': 'p1',
          'variant_id': 'large',
          'name': 'T-shirt',
          'price_satang': 59000,
          'quantity': 1,
        },
      ],
    });

    final selected = cart.selectedItems({'p1:large'});
    expect(selected, hasLength(1));
    expect(selected.single.variantId, 'large');
    expect(selected.single.selection.toJson(), {'product_id': 'p1', 'variant_id': 'large'});
  });
}

class _FakeCartRepository implements CartRepository {
  @override
  Future<CartModel> saveForLater(CartLineSelection line) => throw UnsupportedError('not used');

  @override
  Future<CartModel> moveToCart(CartLineSelection line) => throw UnsupportedError('not used');

  @override
  Future<CartModel> removeSaved(CartLineSelection line) => throw UnsupportedError('not used');

  @override
  Future<BuyAgainResult> buyAgain(String orderId) => throw UnsupportedError('not used');

  bool failMutations = false;
  bool failConfirm = false;
  int closedKeys = 0;
  String paymentStatus = 'pending';
  int getCalls = 0;
  final List<String> checkoutKeys = [];
  final List<String?> addressIds = [];
  final List<String> confirmedPaymentReferences = [];
  String? sellerCouponCode;
  String? platformCouponCode;
  CartModel cart = .fromJson({
    'id': 'cart1',
    'items': [
      {
        'product_id': 'p1',
        'seller_id': 's1',
        'seller_name': 'Mouse Shop',
        'name': 'Mouse',
        'price': 450.5,
        'image': '',
        'quantity': 1,
      },
    ],
  });

  @override
  Future<CartModel> get() async {
    getCalls++;
    return cart;
  }

  @override
  Future<CartModel> update(String productId, int quantity, {String? variantId}) async {
    _maybeFail('/cart/update');
    cart = CartModel(
      id: cart.id,
      items: [
        for (final item in cart.items)
          if (item.productId == productId) item.copyWith(quantity: quantity) else item,
      ],
    );
    return cart;
  }

  @override
  Future<CartModel> remove(String productId, {String? variantId}) async {
    _maybeFail('/cart/remove');
    cart = CartModel(
      id: cart.id,
      items: cart.items.where((item) => item.productId != productId).toList(),
    );
    return cart;
  }

  @override
  Future<CartModel> add(String productId, int quantity, {String? variantId}) =>
      throw UnimplementedError();

  @override
  Future<CartModel> clear() => throw UnimplementedError();

  @override
  Future<CheckoutResult> checkout(
    List<CartLineSelection> lines,
    String idempotencyKey, {
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    Map<String, String> notes = const {},
    int points = 0,
  }) async {
    checkoutKeys.add(idempotencyKey);
    addressIds.add(addressId);
    this.sellerCouponCode = sellerCouponCode;
    this.platformCouponCode = platformCouponCode;
    _maybeFail('/cart/checkout');
    if (closedKeys-- > 0) {
      final request = RequestOptions(path: '/cart/checkout');
      throw DioException.badResponse(
        statusCode: 409,
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: 409,
          data: {'code': 'checkout_closed'},
        ),
      );
    }
    cart = CartModel(id: cart.id, items: const []);
    return CheckoutResult(
      checkoutId: 'checkout-1',
      orderIds: const ['order-1'],
      ordersCreated: 1,
      cart: cart,
      payment: PaymentSession(
        provider: 'mock',
        clientSecret: 'mock_secret',
        reference: 'mock_pi_test',
        status: paymentStatus,
        isMock: true,
      ),
    );
  }

  @override
  Future<CheckoutResult> buyNow(
    String productId,
    int quantity,
    String idempotencyKey, {
    String? variantId,
    String? couponCode,
    String? sellerCouponCode,
    String? platformCouponCode,
    String? addressId,
    String note = '',
    int points = 0,
  }) => throw UnimplementedError();

  @override
  Future<void> confirmMockPayment(String reference) async {
    if (failConfirm) throw StateError('offline');
    confirmedPaymentReferences.add(reference);
  }

  void _maybeFail(String path) {
    if (failMutations) {
      throw DioException.connectionError(
        requestOptions: RequestOptions(path: path),
        reason: 'offline',
      );
    }
  }
}

class _FailingPaymentPresenter implements PaymentPresenter {
  const _FailingPaymentPresenter();

  @override
  Future<void> present(PaymentSession session) {
    throw StateError('Payment was cancelled');
  }
}
