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
      $splashRoute,
      $loginRoute,
      $registerRoute,
      $mainShellRoute,
      $adminRoute,
      $supportRoute,
      $refundRequestsRoute,
      $checkoutRoute,
      $sellerApplyRoute,
      $sellerDashboardRoute,
      $sellerProductFormRoute,
      $sellerProfileEditorRoute,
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

RouteBase get $splashRoute => GoRouteData.$route(
      path: '/splash',
      factory: $SplashRoute._fromState,
    );

mixin $SplashRoute on GoRouteData {
  static SplashRoute _fromState(GoRouterState state) => SplashRoute(
        next: state.uri.queryParameters['next'],
      );

  SplashRoute get _self => this as SplashRoute;

  @override
  String get location => GoRouteData.$location(
        '/splash',
        queryParams: {
          if (_self.next != null) 'next': _self.next,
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

RouteBase get $loginRoute => GoRouteData.$route(
      path: '/login',
      factory: $LoginRoute._fromState,
    );

mixin $LoginRoute on GoRouteData {
  static LoginRoute _fromState(GoRouterState state) => LoginRoute(
        next: state.uri.queryParameters['next'],
      );

  LoginRoute get _self => this as LoginRoute;

  @override
  String get location => GoRouteData.$location(
        '/login',
        queryParams: {
          if (_self.next != null) 'next': _self.next,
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

RouteBase get $registerRoute => GoRouteData.$route(
      path: '/register',
      factory: $RegisterRoute._fromState,
    );

mixin $RegisterRoute on GoRouteData {
  static RegisterRoute _fromState(GoRouterState state) => RegisterRoute(
        next: state.uri.queryParameters['next'],
      );

  RegisterRoute get _self => this as RegisterRoute;

  @override
  String get location => GoRouteData.$location(
        '/register',
        queryParams: {
          if (_self.next != null) 'next': _self.next,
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

RouteBase get $mainShellRoute => StatefulShellRouteData.$route(
      factory: $MainShellRouteExtension._fromState,
      branches: [
        StatefulShellBranchData.$branch(
          routes: [
            GoRouteData.$route(
              path: '/home',
              factory: $HomeRoute._fromState,
            ),
          ],
        ),
        StatefulShellBranchData.$branch(
          routes: [
            GoRouteData.$route(
              path: '/wishlist',
              factory: $WishlistRoute._fromState,
            ),
          ],
        ),
        StatefulShellBranchData.$branch(
          routes: [
            GoRouteData.$route(
              path: '/cart',
              factory: $CartRoute._fromState,
            ),
          ],
        ),
        StatefulShellBranchData.$branch(
          routes: [
            GoRouteData.$route(
              path: '/notifications',
              factory: $NotificationsRoute._fromState,
            ),
          ],
        ),
        StatefulShellBranchData.$branch(
          routes: [
            GoRouteData.$route(
              path: '/profile',
              factory: $ProfileRoute._fromState,
            ),
          ],
        ),
      ],
    );

extension $MainShellRouteExtension on MainShellRoute {
  static MainShellRoute _fromState(GoRouterState state) => const MainShellRoute();
}

mixin $HomeRoute on GoRouteData {
  static HomeRoute _fromState(GoRouterState state) => const HomeRoute();

  @override
  String get location => GoRouteData.$location(
        '/home',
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

mixin $WishlistRoute on GoRouteData {
  static WishlistRoute _fromState(GoRouterState state) => const WishlistRoute();

  @override
  String get location => GoRouteData.$location(
        '/wishlist',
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

mixin $CartRoute on GoRouteData {
  static CartRoute _fromState(GoRouterState state) => const CartRoute();

  @override
  String get location => GoRouteData.$location(
        '/cart',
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

mixin $NotificationsRoute on GoRouteData {
  static NotificationsRoute _fromState(GoRouterState state) => const NotificationsRoute();

  @override
  String get location => GoRouteData.$location(
        '/notifications',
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

mixin $ProfileRoute on GoRouteData {
  static ProfileRoute _fromState(GoRouterState state) => const ProfileRoute();

  @override
  String get location => GoRouteData.$location(
        '/profile',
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

RouteBase get $adminRoute => GoRouteData.$route(
      path: '/admin',
      factory: $AdminRoute._fromState,
    );

mixin $AdminRoute on GoRouteData {
  static AdminRoute _fromState(GoRouterState state) => const AdminRoute();

  @override
  String get location => GoRouteData.$location(
        '/admin',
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

RouteBase get $supportRoute => GoRouteData.$route(
      path: '/support',
      factory: $SupportRoute._fromState,
    );

mixin $SupportRoute on GoRouteData {
  static SupportRoute _fromState(GoRouterState state) => const SupportRoute();

  @override
  String get location => GoRouteData.$location(
        '/support',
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

RouteBase get $refundRequestsRoute => GoRouteData.$route(
      path: '/refund-requests',
      factory: $RefundRequestsRoute._fromState,
    );

mixin $RefundRequestsRoute on GoRouteData {
  static RefundRequestsRoute _fromState(GoRouterState state) => const RefundRequestsRoute();

  @override
  String get location => GoRouteData.$location(
        '/refund-requests',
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

RouteBase get $checkoutRoute => GoRouteData.$route(
      path: '/checkout',
      factory: $CheckoutRoute._fromState,
    );

mixin $CheckoutRoute on GoRouteData {
  static CheckoutRoute _fromState(GoRouterState state) => CheckoutRoute(
        productId: state.uri.queryParameters['productId'],
        variantId: state.uri.queryParameters['variantId'],
        quantity: _$convertMapValue('quantity', state.uri.queryParameters, int.tryParse),
        cartLineIds: state.uri.queryParameters['cartLineIds'],
      );

  CheckoutRoute get _self => this as CheckoutRoute;

  @override
  String get location => GoRouteData.$location(
        '/checkout',
        queryParams: {
          if (_self.productId != null) 'productId': _self.productId,
          if (_self.variantId != null) 'variantId': _self.variantId,
          if (_self.quantity != null) 'quantity': _self.quantity!.toString(),
          if (_self.cartLineIds != null) 'cartLineIds': _self.cartLineIds,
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

T? _$convertMapValue<T>(
  String key,
  Map<String, String> map,
  T? Function(String) converter,
) {
  final value = map[key];
  return value == null ? null : converter(value);
}

RouteBase get $sellerApplyRoute => GoRouteData.$route(
      path: '/seller-apply',
      factory: $SellerApplyRoute._fromState,
    );

mixin $SellerApplyRoute on GoRouteData {
  static SellerApplyRoute _fromState(GoRouterState state) => const SellerApplyRoute();

  @override
  String get location => GoRouteData.$location(
        '/seller-apply',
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

RouteBase get $sellerDashboardRoute => GoRouteData.$route(
      path: '/seller',
      factory: $SellerDashboardRoute._fromState,
    );

mixin $SellerDashboardRoute on GoRouteData {
  static SellerDashboardRoute _fromState(GoRouterState state) => const SellerDashboardRoute();

  @override
  String get location => GoRouteData.$location(
        '/seller',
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

RouteBase get $sellerProductFormRoute => GoRouteData.$route(
      path: '/seller/product',
      factory: $SellerProductFormRoute._fromState,
    );

mixin $SellerProductFormRoute on GoRouteData {
  static SellerProductFormRoute _fromState(GoRouterState state) => SellerProductFormRoute(
        id: state.uri.queryParameters['id'],
      );

  SellerProductFormRoute get _self => this as SellerProductFormRoute;

  @override
  String get location => GoRouteData.$location(
        '/seller/product',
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

RouteBase get $sellerProfileEditorRoute => GoRouteData.$route(
      path: '/seller/profile',
      factory: $SellerProfileEditorRoute._fromState,
    );

mixin $SellerProfileEditorRoute on GoRouteData {
  static SellerProfileEditorRoute _fromState(GoRouterState state) =>
      const SellerProfileEditorRoute();

  @override
  String get location => GoRouteData.$location(
        '/seller/profile',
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
