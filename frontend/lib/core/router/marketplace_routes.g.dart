// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'marketplace_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
      $productDetailRoute,
      $sellerProfileRoute,
      $followingSellersRoute,
      $ordersRoute,
    ];

RouteBase get $productDetailRoute => GoRouteData.$route(
      path: '/products/:id',
      factory: $ProductDetailRoute._fromState,
    );

mixin $ProductDetailRoute on GoRouteData {
  static ProductDetailRoute _fromState(GoRouterState state) => ProductDetailRoute(
        id: state.pathParameters['id']!,
      );

  ProductDetailRoute get _self => this as ProductDetailRoute;

  @override
  String get location => GoRouteData.$location(
        '/products/${Uri.encodeComponent(_self.id)}',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) => context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $sellerProfileRoute => GoRouteData.$route(
      path: '/sellers/:seller',
      factory: $SellerProfileRoute._fromState,
    );

mixin $SellerProfileRoute on GoRouteData {
  static SellerProfileRoute _fromState(GoRouterState state) => SellerProfileRoute(
        seller: state.pathParameters['seller']!,
      );

  SellerProfileRoute get _self => this as SellerProfileRoute;

  @override
  String get location => GoRouteData.$location(
        '/sellers/${Uri.encodeComponent(_self.seller)}',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) => context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $followingSellersRoute => GoRouteData.$route(
      path: '/following',
      factory: $FollowingSellersRoute._fromState,
    );

mixin $FollowingSellersRoute on GoRouteData {
  static FollowingSellersRoute _fromState(GoRouterState state) => const FollowingSellersRoute();

  @override
  String get location => GoRouteData.$location(
        '/following',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) => context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $ordersRoute => GoRouteData.$route(
      path: '/orders',
      factory: $OrdersRoute._fromState,
      routes: [
        GoRouteData.$route(
          path: ':id',
          factory: $OrderDetailRoute._fromState,
        ),
      ],
    );

mixin $OrdersRoute on GoRouteData {
  static OrdersRoute _fromState(GoRouterState state) => const OrdersRoute();

  @override
  String get location => GoRouteData.$location(
        '/orders',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) => context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $OrderDetailRoute on GoRouteData {
  static OrderDetailRoute _fromState(GoRouterState state) => OrderDetailRoute(
        id: state.pathParameters['id']!,
      );

  OrderDetailRoute get _self => this as OrderDetailRoute;

  @override
  String get location => GoRouteData.$location(
        '/orders/${Uri.encodeComponent(_self.id)}',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) => context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}
