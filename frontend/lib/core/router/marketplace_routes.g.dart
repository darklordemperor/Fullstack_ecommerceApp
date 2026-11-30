// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'marketplace_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
      $productDetailRoute,
      $sellerProfileRoute,
      $followingSellersRoute,
      $addressBookRoute,
      $forgotPasswordRoute,
      $verifyEmailRoute,
      $deleteAccountRoute,
      $privacyPolicyRoute,
      $privacySettingsRoute,
      $changePasswordRoute,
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

RouteBase get $addressBookRoute => GoRouteData.$route(
      path: '/addresses',
      factory: $AddressBookRoute._fromState,
      routes: [
        GoRouteData.$route(
          path: 'form',
          factory: $AddressFormRoute._fromState,
        ),
      ],
    );

mixin $AddressBookRoute on GoRouteData {
  static AddressBookRoute _fromState(GoRouterState state) => const AddressBookRoute();

  @override
  String get location => GoRouteData.$location(
        '/addresses',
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

mixin $AddressFormRoute on GoRouteData {
  static AddressFormRoute _fromState(GoRouterState state) => AddressFormRoute(
        id: state.uri.queryParameters['id'],
      );

  AddressFormRoute get _self => this as AddressFormRoute;

  @override
  String get location => GoRouteData.$location(
        '/addresses/form',
        queryParams: {
          if (_self.id != null) 'id': _self.id,
        },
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

RouteBase get $forgotPasswordRoute => GoRouteData.$route(
      path: '/forgot-password',
      factory: $ForgotPasswordRoute._fromState,
    );

mixin $ForgotPasswordRoute on GoRouteData {
  static ForgotPasswordRoute _fromState(GoRouterState state) => ForgotPasswordRoute(
        email: state.uri.queryParameters['email'],
      );

  ForgotPasswordRoute get _self => this as ForgotPasswordRoute;

  @override
  String get location => GoRouteData.$location(
        '/forgot-password',
        queryParams: {
          if (_self.email != null) 'email': _self.email,
        },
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

RouteBase get $verifyEmailRoute => GoRouteData.$route(
      path: '/verify-email',
      factory: $VerifyEmailRoute._fromState,
    );

mixin $VerifyEmailRoute on GoRouteData {
  static VerifyEmailRoute _fromState(GoRouterState state) => const VerifyEmailRoute();

  @override
  String get location => GoRouteData.$location(
        '/verify-email',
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

RouteBase get $deleteAccountRoute => GoRouteData.$route(
      path: '/delete-account',
      factory: $DeleteAccountRoute._fromState,
    );

mixin $DeleteAccountRoute on GoRouteData {
  static DeleteAccountRoute _fromState(GoRouterState state) => const DeleteAccountRoute();

  @override
  String get location => GoRouteData.$location(
        '/delete-account',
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

RouteBase get $privacyPolicyRoute => GoRouteData.$route(
      path: '/privacy-policy',
      factory: $PrivacyPolicyRoute._fromState,
    );

mixin $PrivacyPolicyRoute on GoRouteData {
  static PrivacyPolicyRoute _fromState(GoRouterState state) => const PrivacyPolicyRoute();

  @override
  String get location => GoRouteData.$location(
        '/privacy-policy',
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

RouteBase get $privacySettingsRoute => GoRouteData.$route(
      path: '/privacy',
      factory: $PrivacySettingsRoute._fromState,
    );

mixin $PrivacySettingsRoute on GoRouteData {
  static PrivacySettingsRoute _fromState(GoRouterState state) => const PrivacySettingsRoute();

  @override
  String get location => GoRouteData.$location(
        '/privacy',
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

RouteBase get $changePasswordRoute => GoRouteData.$route(
      path: '/change-password',
      factory: $ChangePasswordRoute._fromState,
    );

mixin $ChangePasswordRoute on GoRouteData {
  static ChangePasswordRoute _fromState(GoRouterState state) => const ChangePasswordRoute();

  @override
  String get location => GoRouteData.$location(
        '/change-password',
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
