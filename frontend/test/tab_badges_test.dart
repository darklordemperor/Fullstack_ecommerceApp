import 'dart:async';

import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/cart_model.dart';
import 'package:ecommerce_frontend/features/cart/domain/repositories/cart_repository.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:ecommerce_frontend/features/home/domain/entities/tab_badge_counts.dart';
import 'package:ecommerce_frontend/features/home/domain/repositories/tab_badge_repository.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/tab_badges_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/responsive_fixtures.dart';

class _Account extends SignedInAuthStub {
  void show(AuthState account) => state = account;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Badges badges;
  late _Cart cart;
  late ProviderContainer container;

  setUp(() {
    badges = _Badges();
    cart = _Cart();
    container = .test(
      overrides: [
        authProvider.overrideWith(_Account.new),
        tabBadgeRepositoryProvider.overrideWithValue(badges),
        cartRepositoryProvider.overrideWithValue(cart),
      ],
    );
  });

  test('the numbers come from the small answer, without the cart', () async {
    container.listen(tabBadgesProvider, (_, _) {});
    badges.answer(cart: 2, notifications: 5);
    await pumpEventQueue();

    expect(container.read(tabBadgesProvider).cartProducts, 2);
    expect(container.read(tabBadgesProvider).unreadNotifications, 5);
    expect(cart.reads, 0);
  });

  test('a number told meanwhile is newer than the answer', () async {
    container.listen(tabBadgesProvider, (_, _) {});
    container.read(tabBadgesProvider.notifier).showNotifications(0);
    badges.answer(cart: 2, notifications: 5);
    await pumpEventQueue();

    expect(container.read(tabBadgesProvider).cartProducts, 2);
    expect(container.read(tabBadgesProvider).unreadNotifications, 0);
  });

  test('adding to a cart that was never opened keeps the added product', () async {
    container.listen(tabBadgesProvider, (_, _) {});
    final adding = container.read(cartProvider.notifier).add('lamp', 1);
    cart.added.complete(_cartOf(['mug', 'lamp']));
    await adding;
    // The read that opened the cart started before the product was added.
    cart.opened.complete(_cartOf(['mug']));
    await pumpEventQueue();

    expect(container.read(cartProvider).requireValue.count, 2);
    expect(container.read(tabBadgesProvider).cartProducts, 2);
  });

  test('nothing is asked after signing out, until the next sign-in', () async {
    container.listen(tabBadgesProvider, (_, _) {});
    final asked = badges.reads;
    final account = container.read(authProvider.notifier) as _Account;

    account.show(const Unauthenticated());
    container.read(sessionEpochProvider.notifier).advance();
    await pumpEventQueue();
    expect(badges.reads, asked);

    account.show(const Authenticated(responsiveUser));
    await pumpEventQueue();
    expect(badges.reads, asked + 1);
  });

  test('an answer for the account that signed out is dropped', () async {
    container.listen(tabBadgesProvider, (_, _) {});
    final first = badges.pending;
    container.read(sessionEpochProvider.notifier).advance();
    await pumpEventQueue();
    badges.answer(cart: 1, notifications: 0);
    await pumpEventQueue();
    first.complete(const TabBadgeCounts(cartProducts: 9, unreadNotifications: 9));
    await pumpEventQueue();

    expect(container.read(tabBadgesProvider).cartProducts, 1);
  });
}

CartModel _cartOf(List<String> products) => .fromJson({
  'items': [
    for (final id in products)
      {'product_id': id, 'seller_id': 'shop', 'name': id, 'price': 10, 'quantity': 1},
  ],
});

class _Badges implements TabBadgeRepository {
  Completer<TabBadgeCounts> pending = Completer();
  int reads = 0;

  void answer({required int cart, required int notifications}) =>
      pending.complete(TabBadgeCounts(cartProducts: cart, unreadNotifications: notifications));

  @override
  Future<TabBadgeCounts> counts() {
    reads++;
    return (pending = Completer()).future;
  }
}

class _Cart extends Fake implements CartRepository {
  final opened = Completer<CartModel>();
  final added = Completer<CartModel>();
  int reads = 0;

  @override
  Future<CartModel> get() {
    reads++;
    return opened.future;
  }

  @override
  Future<CartModel> add(String productId, int quantity, {String? variantId}) => added.future;
}
