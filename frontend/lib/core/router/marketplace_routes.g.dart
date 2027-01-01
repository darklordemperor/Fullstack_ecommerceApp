// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'marketplace_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $productDetailRoute,
  $sellerProfileRoute,
  $sharedWishlistRoute,
  $followingSellersRoute,
  $addressBookRoute,
  $forgotPasswordRoute,
  $verifyEmailRoute,
  $deleteAccountRoute,
  $privacyPolicyRoute,
  $privacySettingsRoute,
  $changePasswordRoute,
  $changeEmailRoute,
  $compareRoute,
  $voucherWalletRoute,
  $pointsRoute,
  $signedInDevicesRoute,
  $ordersRoute,
  $splashRoute,
  $loginRoute,
  $registerRoute,
  $mainShellRoute,
  $adminRoute,
  $returnsRoute,
  $chatsRoute,
  $supportRoute,
  $refundRequestsRoute,
  $checkoutRoute,
  $sellerApplyRoute,
  $sellerDashboardRoute,
  $sellerProductFormRoute,
  $productImportRoute,
  $shipOrdersRoute,
  $stockForecastRoute,
  $sellerBundlesRoute,
  $shopSectionsRoute,
  $changeProductsRoute,
  $shopNewsRoute,
  $productUpdateRoute,
  $sellerProfileEditorRoute,
  $shopStaffRoute,
  $shopWorkRoute,
];

RouteBase get $productDetailRoute => GoRouteData.$route(
  path: '/products/:id',
  hasOverriddenOnExit: false,
  factory: $ProductDetailRoute._fromState,
);

mixin $ProductDetailRoute on GoRouteData {
  static ProductDetailRoute _fromState(GoRouterState state) =>
      ProductDetailRoute(id: state.pathParameters['id']!);

  ProductDetailRoute get _self => this as ProductDetailRoute;

  @override
  String get location =>
      GoRouteData.$location('/products/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $sellerProfileRoute => GoRouteData.$route(
  path: '/sellers/:seller',
  hasOverriddenOnExit: false,
  factory: $SellerProfileRoute._fromState,
);

mixin $SellerProfileRoute on GoRouteData {
  static SellerProfileRoute _fromState(GoRouterState state) =>
      SellerProfileRoute(seller: state.pathParameters['seller']!);

  SellerProfileRoute get _self => this as SellerProfileRoute;

  @override
  String get location =>
      GoRouteData.$location('/sellers/${Uri.encodeComponent(_self.seller)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $sharedWishlistRoute => GoRouteData.$route(
  path: '/wishlists/:code',
  hasOverriddenOnExit: false,
  factory: $SharedWishlistRoute._fromState,
);

mixin $SharedWishlistRoute on GoRouteData {
  static SharedWishlistRoute _fromState(GoRouterState state) =>
      SharedWishlistRoute(code: state.pathParameters['code']!);

  SharedWishlistRoute get _self => this as SharedWishlistRoute;

  @override
  String get location =>
      GoRouteData.$location('/wishlists/${Uri.encodeComponent(_self.code)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $followingSellersRoute => GoRouteData.$route(
  path: '/following',
  hasOverriddenOnExit: false,
  factory: $FollowingSellersRoute._fromState,
);

mixin $FollowingSellersRoute on GoRouteData {
  static FollowingSellersRoute _fromState(GoRouterState state) =>
      const FollowingSellersRoute();

  @override
  String get location => GoRouteData.$location('/following');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addressBookRoute => GoRouteData.$route(
  path: '/addresses',
  hasOverriddenOnExit: false,
  factory: $AddressBookRoute._fromState,
  routes: [
    GoRouteData.$route(
      path: 'form',
      hasOverriddenOnExit: false,
      factory: $AddressFormRoute._fromState,
    ),
  ],
);

mixin $AddressBookRoute on GoRouteData {
  static AddressBookRoute _fromState(GoRouterState state) =>
      const AddressBookRoute();

  @override
  String get location => GoRouteData.$location('/addresses');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $AddressFormRoute on GoRouteData {
  static AddressFormRoute _fromState(GoRouterState state) =>
      AddressFormRoute(id: state.uri.queryParameters['id']);

  AddressFormRoute get _self => this as AddressFormRoute;

  @override
  String get location => GoRouteData.$location(
    '/addresses/form',
    queryParams: {if (_self.id != null) 'id': _self.id},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $forgotPasswordRoute => GoRouteData.$route(
  path: '/forgot-password',
  hasOverriddenOnExit: false,
  factory: $ForgotPasswordRoute._fromState,
);

mixin $ForgotPasswordRoute on GoRouteData {
  static ForgotPasswordRoute _fromState(GoRouterState state) =>
      ForgotPasswordRoute(email: state.uri.queryParameters['email']);

  ForgotPasswordRoute get _self => this as ForgotPasswordRoute;

  @override
  String get location => GoRouteData.$location(
    '/forgot-password',
    queryParams: {if (_self.email != null) 'email': _self.email},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $verifyEmailRoute => GoRouteData.$route(
  path: '/verify-email',
  hasOverriddenOnExit: false,
  factory: $VerifyEmailRoute._fromState,
);

mixin $VerifyEmailRoute on GoRouteData {
  static VerifyEmailRoute _fromState(GoRouterState state) =>
      const VerifyEmailRoute();

  @override
  String get location => GoRouteData.$location('/verify-email');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $deleteAccountRoute => GoRouteData.$route(
  path: '/delete-account',
  hasOverriddenOnExit: false,
  factory: $DeleteAccountRoute._fromState,
);

mixin $DeleteAccountRoute on GoRouteData {
  static DeleteAccountRoute _fromState(GoRouterState state) =>
      const DeleteAccountRoute();

  @override
  String get location => GoRouteData.$location('/delete-account');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $privacyPolicyRoute => GoRouteData.$route(
  path: '/privacy-policy',
  hasOverriddenOnExit: false,
  factory: $PrivacyPolicyRoute._fromState,
);

mixin $PrivacyPolicyRoute on GoRouteData {
  static PrivacyPolicyRoute _fromState(GoRouterState state) =>
      const PrivacyPolicyRoute();

  @override
  String get location => GoRouteData.$location('/privacy-policy');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $privacySettingsRoute => GoRouteData.$route(
  path: '/privacy',
  hasOverriddenOnExit: false,
  factory: $PrivacySettingsRoute._fromState,
);

mixin $PrivacySettingsRoute on GoRouteData {
  static PrivacySettingsRoute _fromState(GoRouterState state) =>
      const PrivacySettingsRoute();

  @override
  String get location => GoRouteData.$location('/privacy');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $changePasswordRoute => GoRouteData.$route(
  path: '/change-password',
  hasOverriddenOnExit: false,
  factory: $ChangePasswordRoute._fromState,
);

mixin $ChangePasswordRoute on GoRouteData {
  static ChangePasswordRoute _fromState(GoRouterState state) =>
      const ChangePasswordRoute();

  @override
  String get location => GoRouteData.$location('/change-password');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $changeEmailRoute => GoRouteData.$route(
  path: '/change-email',
  hasOverriddenOnExit: false,
  factory: $ChangeEmailRoute._fromState,
);

mixin $ChangeEmailRoute on GoRouteData {
  static ChangeEmailRoute _fromState(GoRouterState state) =>
      const ChangeEmailRoute();

  @override
  String get location => GoRouteData.$location('/change-email');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $compareRoute => GoRouteData.$route(
  path: '/compare',
  hasOverriddenOnExit: false,
  factory: $CompareRoute._fromState,
);

mixin $CompareRoute on GoRouteData {
  static CompareRoute _fromState(GoRouterState state) => const CompareRoute();

  @override
  String get location => GoRouteData.$location('/compare');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $voucherWalletRoute => GoRouteData.$route(
  path: '/vouchers',
  hasOverriddenOnExit: false,
  factory: $VoucherWalletRoute._fromState,
);

mixin $VoucherWalletRoute on GoRouteData {
  static VoucherWalletRoute _fromState(GoRouterState state) =>
      const VoucherWalletRoute();

  @override
  String get location => GoRouteData.$location('/vouchers');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $pointsRoute => GoRouteData.$route(
  path: '/points',
  hasOverriddenOnExit: false,
  factory: $PointsRoute._fromState,
);

mixin $PointsRoute on GoRouteData {
  static PointsRoute _fromState(GoRouterState state) => const PointsRoute();

  @override
  String get location => GoRouteData.$location('/points');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $signedInDevicesRoute => GoRouteData.$route(
  path: '/devices',
  hasOverriddenOnExit: false,
  factory: $SignedInDevicesRoute._fromState,
);

mixin $SignedInDevicesRoute on GoRouteData {
  static SignedInDevicesRoute _fromState(GoRouterState state) =>
      const SignedInDevicesRoute();

  @override
  String get location => GoRouteData.$location('/devices');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $ordersRoute => GoRouteData.$route(
  path: '/orders',
  hasOverriddenOnExit: false,
  factory: $OrdersRoute._fromState,
  routes: [
    GoRouteData.$route(
      path: ':id',
      hasOverriddenOnExit: false,
      factory: $OrderDetailRoute._fromState,
    ),
  ],
);

mixin $OrdersRoute on GoRouteData {
  static OrdersRoute _fromState(GoRouterState state) => const OrdersRoute();

  @override
  String get location => GoRouteData.$location('/orders');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $OrderDetailRoute on GoRouteData {
  static OrderDetailRoute _fromState(GoRouterState state) =>
      OrderDetailRoute(id: state.pathParameters['id']!);

  OrderDetailRoute get _self => this as OrderDetailRoute;

  @override
  String get location =>
      GoRouteData.$location('/orders/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $splashRoute => GoRouteData.$route(
  path: '/splash',
  hasOverriddenOnExit: false,
  factory: $SplashRoute._fromState,
);

mixin $SplashRoute on GoRouteData {
  static SplashRoute _fromState(GoRouterState state) =>
      SplashRoute(next: state.uri.queryParameters['next']);

  SplashRoute get _self => this as SplashRoute;

  @override
  String get location => GoRouteData.$location(
    '/splash',
    queryParams: {if (_self.next != null) 'next': _self.next},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $loginRoute => GoRouteData.$route(
  path: '/login',
  hasOverriddenOnExit: false,
  factory: $LoginRoute._fromState,
);

mixin $LoginRoute on GoRouteData {
  static LoginRoute _fromState(GoRouterState state) =>
      LoginRoute(next: state.uri.queryParameters['next']);

  LoginRoute get _self => this as LoginRoute;

  @override
  String get location => GoRouteData.$location(
    '/login',
    queryParams: {if (_self.next != null) 'next': _self.next},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $registerRoute => GoRouteData.$route(
  path: '/register',
  hasOverriddenOnExit: false,
  factory: $RegisterRoute._fromState,
);

mixin $RegisterRoute on GoRouteData {
  static RegisterRoute _fromState(GoRouterState state) =>
      RegisterRoute(next: state.uri.queryParameters['next']);

  RegisterRoute get _self => this as RegisterRoute;

  @override
  String get location => GoRouteData.$location(
    '/register',
    queryParams: {if (_self.next != null) 'next': _self.next},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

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
          hasOverriddenOnExit: false,
          factory: $HomeRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/wishlist',
          hasOverriddenOnExit: false,
          factory: $WishlistRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/cart',
          hasOverriddenOnExit: false,
          factory: $CartRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/notifications',
          hasOverriddenOnExit: false,
          factory: $NotificationsRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/profile',
          hasOverriddenOnExit: false,
          factory: $ProfileRoute._fromState,
        ),
      ],
    ),
  ],
);

extension $MainShellRouteExtension on MainShellRoute {
  static MainShellRoute _fromState(GoRouterState state) =>
      const MainShellRoute();
}

mixin $HomeRoute on GoRouteData {
  static HomeRoute _fromState(GoRouterState state) => const HomeRoute();

  @override
  String get location => GoRouteData.$location('/home');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $WishlistRoute on GoRouteData {
  static WishlistRoute _fromState(GoRouterState state) => const WishlistRoute();

  @override
  String get location => GoRouteData.$location('/wishlist');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CartRoute on GoRouteData {
  static CartRoute _fromState(GoRouterState state) => const CartRoute();

  @override
  String get location => GoRouteData.$location('/cart');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $NotificationsRoute on GoRouteData {
  static NotificationsRoute _fromState(GoRouterState state) =>
      const NotificationsRoute();

  @override
  String get location => GoRouteData.$location('/notifications');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ProfileRoute on GoRouteData {
  static ProfileRoute _fromState(GoRouterState state) => const ProfileRoute();

  @override
  String get location => GoRouteData.$location('/profile');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $adminRoute => GoRouteData.$route(
  path: '/admin',
  hasOverriddenOnExit: false,
  factory: $AdminRoute._fromState,
);

mixin $AdminRoute on GoRouteData {
  static AdminRoute _fromState(GoRouterState state) => const AdminRoute();

  @override
  String get location => GoRouteData.$location('/admin');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $returnsRoute => GoRouteData.$route(
  path: '/returns',
  hasOverriddenOnExit: false,
  factory: $ReturnsRoute._fromState,
);

mixin $ReturnsRoute on GoRouteData {
  static ReturnsRoute _fromState(GoRouterState state) => ReturnsRoute(
    seller:
        _$convertMapValue(
          'seller',
          state.uri.queryParameters,
          _$boolConverter,
        ) ??
        false,
  );

  ReturnsRoute get _self => this as ReturnsRoute;

  @override
  String get location => GoRouteData.$location(
    '/returns',
    queryParams: {if (_self.seller != false) 'seller': _self.seller.toString()},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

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

bool _$boolConverter(String value) {
  switch (value) {
    case 'true':
      return true;
    case 'false':
      return false;
    default:
      throw UnsupportedError('Cannot convert "$value" into a bool.');
  }
}

RouteBase get $chatsRoute => GoRouteData.$route(
  path: '/chats',
  hasOverriddenOnExit: false,
  factory: $ChatsRoute._fromState,
  routes: [
    GoRouteData.$route(
      path: ':id',
      hasOverriddenOnExit: false,
      factory: $ChatRoute._fromState,
    ),
  ],
);

mixin $ChatsRoute on GoRouteData {
  static ChatsRoute _fromState(GoRouterState state) => ChatsRoute(
    seller:
        _$convertMapValue(
          'seller',
          state.uri.queryParameters,
          _$boolConverter,
        ) ??
        false,
  );

  ChatsRoute get _self => this as ChatsRoute;

  @override
  String get location => GoRouteData.$location(
    '/chats',
    queryParams: {if (_self.seller != false) 'seller': _self.seller.toString()},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ChatRoute on GoRouteData {
  static ChatRoute _fromState(GoRouterState state) => ChatRoute(
    id: state.pathParameters['id']!,
    title: state.uri.queryParameters['title'] ?? '',
    seller:
        _$convertMapValue(
          'seller',
          state.uri.queryParameters,
          _$boolConverter,
        ) ??
        false,
  );

  ChatRoute get _self => this as ChatRoute;

  @override
  String get location => GoRouteData.$location(
    '/chats/${Uri.encodeComponent(_self.id)}',
    queryParams: {
      if (_self.title != '') 'title': _self.title,
      if (_self.seller != false) 'seller': _self.seller.toString(),
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $supportRoute => GoRouteData.$route(
  path: '/support',
  hasOverriddenOnExit: false,
  factory: $SupportRoute._fromState,
);

mixin $SupportRoute on GoRouteData {
  static SupportRoute _fromState(GoRouterState state) => const SupportRoute();

  @override
  String get location => GoRouteData.$location('/support');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $refundRequestsRoute => GoRouteData.$route(
  path: '/refund-requests',
  hasOverriddenOnExit: false,
  factory: $RefundRequestsRoute._fromState,
);

mixin $RefundRequestsRoute on GoRouteData {
  static RefundRequestsRoute _fromState(GoRouterState state) =>
      const RefundRequestsRoute();

  @override
  String get location => GoRouteData.$location('/refund-requests');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $checkoutRoute => GoRouteData.$route(
  path: '/checkout',
  hasOverriddenOnExit: false,
  factory: $CheckoutRoute._fromState,
);

mixin $CheckoutRoute on GoRouteData {
  static CheckoutRoute _fromState(GoRouterState state) => CheckoutRoute(
    productId: state.uri.queryParameters['productId'],
    variantId: state.uri.queryParameters['variantId'],
    quantity: _$convertMapValue(
      'quantity',
      state.uri.queryParameters,
      int.tryParse,
    ),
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
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $sellerApplyRoute => GoRouteData.$route(
  path: '/seller-apply',
  hasOverriddenOnExit: false,
  factory: $SellerApplyRoute._fromState,
);

mixin $SellerApplyRoute on GoRouteData {
  static SellerApplyRoute _fromState(GoRouterState state) =>
      const SellerApplyRoute();

  @override
  String get location => GoRouteData.$location('/seller-apply');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $sellerDashboardRoute => GoRouteData.$route(
  path: '/seller',
  hasOverriddenOnExit: false,
  factory: $SellerDashboardRoute._fromState,
);

mixin $SellerDashboardRoute on GoRouteData {
  static SellerDashboardRoute _fromState(GoRouterState state) =>
      const SellerDashboardRoute();

  @override
  String get location => GoRouteData.$location('/seller');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $sellerProductFormRoute => GoRouteData.$route(
  path: '/seller/product',
  hasOverriddenOnExit: false,
  factory: $SellerProductFormRoute._fromState,
);

mixin $SellerProductFormRoute on GoRouteData {
  static SellerProductFormRoute _fromState(GoRouterState state) =>
      SellerProductFormRoute(id: state.uri.queryParameters['id']);

  SellerProductFormRoute get _self => this as SellerProductFormRoute;

  @override
  String get location => GoRouteData.$location(
    '/seller/product',
    queryParams: {if (_self.id != null) 'id': _self.id},
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $productImportRoute => GoRouteData.$route(
  path: '/seller/import',
  hasOverriddenOnExit: false,
  factory: $ProductImportRoute._fromState,
);

mixin $ProductImportRoute on GoRouteData {
  static ProductImportRoute _fromState(GoRouterState state) =>
      const ProductImportRoute();

  @override
  String get location => GoRouteData.$location('/seller/import');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $shipOrdersRoute => GoRouteData.$route(
  path: '/seller/ship-orders',
  hasOverriddenOnExit: false,
  factory: $ShipOrdersRoute._fromState,
);

mixin $ShipOrdersRoute on GoRouteData {
  static ShipOrdersRoute _fromState(GoRouterState state) =>
      const ShipOrdersRoute();

  @override
  String get location => GoRouteData.$location('/seller/ship-orders');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $stockForecastRoute => GoRouteData.$route(
  path: '/seller/stock-forecast',
  hasOverriddenOnExit: false,
  factory: $StockForecastRoute._fromState,
);

mixin $StockForecastRoute on GoRouteData {
  static StockForecastRoute _fromState(GoRouterState state) =>
      const StockForecastRoute();

  @override
  String get location => GoRouteData.$location('/seller/stock-forecast');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $sellerBundlesRoute => GoRouteData.$route(
  path: '/seller/bundles',
  hasOverriddenOnExit: false,
  factory: $SellerBundlesRoute._fromState,
);

mixin $SellerBundlesRoute on GoRouteData {
  static SellerBundlesRoute _fromState(GoRouterState state) =>
      const SellerBundlesRoute();

  @override
  String get location => GoRouteData.$location('/seller/bundles');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $shopSectionsRoute => GoRouteData.$route(
  path: '/seller/shop-sections',
  hasOverriddenOnExit: false,
  factory: $ShopSectionsRoute._fromState,
);

mixin $ShopSectionsRoute on GoRouteData {
  static ShopSectionsRoute _fromState(GoRouterState state) =>
      const ShopSectionsRoute();

  @override
  String get location => GoRouteData.$location('/seller/shop-sections');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $changeProductsRoute => GoRouteData.$route(
  path: '/seller/change-products',
  hasOverriddenOnExit: false,
  factory: $ChangeProductsRoute._fromState,
);

mixin $ChangeProductsRoute on GoRouteData {
  static ChangeProductsRoute _fromState(GoRouterState state) =>
      const ChangeProductsRoute();

  @override
  String get location => GoRouteData.$location('/seller/change-products');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $shopNewsRoute => GoRouteData.$route(
  path: '/seller/news',
  hasOverriddenOnExit: false,
  factory: $ShopNewsRoute._fromState,
);

mixin $ShopNewsRoute on GoRouteData {
  static ShopNewsRoute _fromState(GoRouterState state) => const ShopNewsRoute();

  @override
  String get location => GoRouteData.$location('/seller/news');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $productUpdateRoute => GoRouteData.$route(
  path: '/seller/update-products',
  hasOverriddenOnExit: false,
  factory: $ProductUpdateRoute._fromState,
);

mixin $ProductUpdateRoute on GoRouteData {
  static ProductUpdateRoute _fromState(GoRouterState state) =>
      const ProductUpdateRoute();

  @override
  String get location => GoRouteData.$location('/seller/update-products');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $sellerProfileEditorRoute => GoRouteData.$route(
  path: '/seller/profile',
  hasOverriddenOnExit: false,
  factory: $SellerProfileEditorRoute._fromState,
);

mixin $SellerProfileEditorRoute on GoRouteData {
  static SellerProfileEditorRoute _fromState(GoRouterState state) =>
      const SellerProfileEditorRoute();

  @override
  String get location => GoRouteData.$location('/seller/profile');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $shopStaffRoute => GoRouteData.$route(
  path: '/seller/staff',
  hasOverriddenOnExit: false,
  factory: $ShopStaffRoute._fromState,
);

mixin $ShopStaffRoute on GoRouteData {
  static ShopStaffRoute _fromState(GoRouterState state) =>
      const ShopStaffRoute();

  @override
  String get location => GoRouteData.$location('/seller/staff');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $shopWorkRoute => GoRouteData.$route(
  path: '/shop-work',
  hasOverriddenOnExit: false,
  factory: $ShopWorkRoute._fromState,
);

mixin $ShopWorkRoute on GoRouteData {
  static ShopWorkRoute _fromState(GoRouterState state) => const ShopWorkRoute();

  @override
  String get location => GoRouteData.$location('/shop-work');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}
