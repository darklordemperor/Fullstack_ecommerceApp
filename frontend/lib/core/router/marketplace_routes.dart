import 'dart:async';

import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/features/address/presentation/screens/address_book_screen.dart';
import 'package:ecommerce_frontend/features/address/presentation/screens/address_form_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/change_password_screen.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/order_detail_screen.dart';
import 'package:ecommerce_frontend/features/order/presentation/screens/orders_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/screens/product_detail_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/following_sellers_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_storefront_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

part 'marketplace_routes.g.dart';

@TypedGoRoute<ProductDetailRoute>(path: '/products/:id')
class ProductDetailRoute extends GoRouteData with $ProductDetailRoute {
  const ProductDetailRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    MarketplaceRouteTelemetry.record(
      state.uri,
      resource: 'product',
      id: id,
    );
    return ProductDetailScreen(id: id);
  }
}

@TypedGoRoute<SellerProfileRoute>(path: '/sellers/:seller')
class SellerProfileRoute extends GoRouteData with $SellerProfileRoute {
  const SellerProfileRoute({required this.seller});

  final String seller;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    MarketplaceRouteTelemetry.record(
      state.uri,
      resource: 'seller',
      id: seller,
    );
    return SellerStorefrontScreen(sellerKey: seller);
  }
}

abstract final class MarketplaceRouteTelemetry {
  static Map<String, Object>? parameters(
    Uri uri, {
    required String resource,
    required String id,
  }) {
    final source = uri.queryParameters['utm_source'];
    if (source == null || source.isEmpty) return null;
    return {
      'resource': resource,
      'resource_id': id,
      'source': source,
      if (uri.queryParameters['utm_medium'] case final medium?) 'medium': medium,
    };
  }

  static void record(
    Uri uri, {
    required String resource,
    required String id,
  }) {
    final eventParameters = parameters(
      uri,
      resource: resource,
      id: id,
    );
    if (eventParameters == null) return;
    unawaited(
      AnalyticsLog.event(
        'marketplace_deep_link_open',
        parameters: eventParameters,
      ),
    );
  }
}

@TypedGoRoute<FollowingSellersRoute>(path: '/following')
class FollowingSellersRoute extends GoRouteData with $FollowingSellersRoute {
  const FollowingSellersRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const FollowingSellersScreen();
  }
}

/// The customer's address book, with the create/edit form as a child route.
@TypedGoRoute<AddressBookRoute>(
  path: '/addresses',
  routes: [
    TypedGoRoute<AddressFormRoute>(path: 'form'),
  ],
)
class AddressBookRoute extends GoRouteData with $AddressBookRoute {
  const AddressBookRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const AddressBookScreen();
  }
}

/// Creates an entry, or edits the entry with [id].
class AddressFormRoute extends GoRouteData with $AddressFormRoute {
  const AddressFormRoute({this.id});

  final String? id;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return AddressFormScreen(addressId: id);
  }
}

/// Signed-in password change; reached from the profile screen.
@TypedGoRoute<ChangePasswordRoute>(path: '/change-password')
class ChangePasswordRoute extends GoRouteData with $ChangePasswordRoute {
  const ChangePasswordRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const ChangePasswordScreen();
  }
}

@TypedGoRoute<OrdersRoute>(
  path: '/orders',
  routes: [
    TypedGoRoute<OrderDetailRoute>(path: ':id'),
  ],
)
class OrdersRoute extends GoRouteData with $OrdersRoute {
  const OrdersRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return const OrdersScreen();
  }
}

class OrderDetailRoute extends GoRouteData with $OrderDetailRoute {
  const OrderDetailRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) {
    return OrderDetailScreen(id: id);
  }
}
