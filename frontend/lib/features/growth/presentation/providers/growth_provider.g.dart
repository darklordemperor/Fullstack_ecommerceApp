// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'growth_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(growthRepository)
final growthRepositoryProvider = GrowthRepositoryProvider._();

final class GrowthRepositoryProvider
    extends
        $FunctionalProvider<
          GrowthRepository,
          GrowthRepository,
          GrowthRepository
        >
    with $Provider<GrowthRepository> {
  GrowthRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'growthRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$growthRepositoryHash();

  @$internal
  @override
  $ProviderElement<GrowthRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GrowthRepository create(Ref ref) {
    return growthRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GrowthRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GrowthRepository>(value),
    );
  }
}

String _$growthRepositoryHash() => r'f97f4ea5a2975a9b56f7ea4ada0310d2cd00977b';

@ProviderFor(wishlist)
final wishlistProvider = WishlistProvider._();

final class WishlistProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProductModel>>,
          List<ProductModel>,
          FutureOr<List<ProductModel>>
        >
    with
        $FutureModifier<List<ProductModel>>,
        $FutureProvider<List<ProductModel>> {
  WishlistProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'wishlistProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$wishlistHash();

  @$internal
  @override
  $FutureProviderElement<List<ProductModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductModel>> create(Ref ref) {
    return wishlist(ref);
  }
}

String _$wishlistHash() => r'85dfe4ca696c9d7cae6224c55b9bf4e85665667f';

@ProviderFor(wishlistStatus)
final wishlistStatusProvider = WishlistStatusFamily._();

final class WishlistStatusProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  WishlistStatusProvider._({
    required WishlistStatusFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'wishlistStatusProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$wishlistStatusHash();

  @override
  String toString() {
    return r'wishlistStatusProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    final argument = this.argument as String;
    return wishlistStatus(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is WishlistStatusProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$wishlistStatusHash() => r'6de9d917afa022fa278ba5bad126f609ddae4d09';

final class WishlistStatusFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<bool>, String> {
  WishlistStatusFamily._()
    : super(
        retry: null,
        name: r'wishlistStatusProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  WishlistStatusProvider call(String productId) =>
      WishlistStatusProvider._(argument: productId, from: this);

  @override
  String toString() => r'wishlistStatusProvider';
}

@ProviderFor(restockAlertStatus)
final restockAlertStatusProvider = RestockAlertStatusFamily._();

final class RestockAlertStatusProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  RestockAlertStatusProvider._({
    required RestockAlertStatusFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'restockAlertStatusProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$restockAlertStatusHash();

  @override
  String toString() {
    return r'restockAlertStatusProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    final argument = this.argument as String;
    return restockAlertStatus(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RestockAlertStatusProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$restockAlertStatusHash() =>
    r'a47e04fd93488e480af0116539d8e5729a4cca9a';

final class RestockAlertStatusFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<bool>, String> {
  RestockAlertStatusFamily._()
    : super(
        retry: null,
        name: r'restockAlertStatusProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  RestockAlertStatusProvider call(String productId) =>
      RestockAlertStatusProvider._(argument: productId, from: this);

  @override
  String toString() => r'restockAlertStatusProvider';
}

@ProviderFor(recentlyViewed)
final recentlyViewedProvider = RecentlyViewedProvider._();

final class RecentlyViewedProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProductModel>>,
          List<ProductModel>,
          FutureOr<List<ProductModel>>
        >
    with
        $FutureModifier<List<ProductModel>>,
        $FutureProvider<List<ProductModel>> {
  RecentlyViewedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentlyViewedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentlyViewedHash();

  @$internal
  @override
  $FutureProviderElement<List<ProductModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductModel>> create(Ref ref) {
    return recentlyViewed(ref);
  }
}

String _$recentlyViewedHash() => r'b2268be35a1eaaf7b7a6f5176f5c03a068a094d0';

@ProviderFor(reviews)
final reviewsProvider = ReviewsFamily._();

final class ReviewsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ReviewPageModel>,
          ReviewPageModel,
          FutureOr<ReviewPageModel>
        >
    with $FutureModifier<ReviewPageModel>, $FutureProvider<ReviewPageModel> {
  ReviewsProvider._({
    required ReviewsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'reviewsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$reviewsHash();

  @override
  String toString() {
    return r'reviewsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ReviewPageModel> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ReviewPageModel> create(Ref ref) {
    final argument = this.argument as String;
    return reviews(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ReviewsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$reviewsHash() => r'e4fbea26c2cc8abd21c41f2faf4dabb36bd96723';

final class ReviewsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ReviewPageModel>, String> {
  ReviewsFamily._()
    : super(
        retry: null,
        name: r'reviewsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ReviewsProvider call(String productId) =>
      ReviewsProvider._(argument: productId, from: this);

  @override
  String toString() => r'reviewsProvider';
}

/// Reads on in a product's reviews. Starts again when the first page does:
/// another order or filter, or a review written meanwhile.

@ProviderFor(MoreReviews)
final moreReviewsProvider = MoreReviewsFamily._();

/// Reads on in a product's reviews. Starts again when the first page does:
/// another order or filter, or a review written meanwhile.
final class MoreReviewsProvider
    extends $NotifierProvider<MoreReviews, MoreReviewsState> {
  /// Reads on in a product's reviews. Starts again when the first page does:
  /// another order or filter, or a review written meanwhile.
  MoreReviewsProvider._({
    required MoreReviewsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'moreReviewsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$moreReviewsHash();

  @override
  String toString() {
    return r'moreReviewsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  MoreReviews create() => MoreReviews();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MoreReviewsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MoreReviewsState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MoreReviewsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$moreReviewsHash() => r'6f387c278486d75ceb0d83609f44b151272414f4';

/// Reads on in a product's reviews. Starts again when the first page does:
/// another order or filter, or a review written meanwhile.

final class MoreReviewsFamily extends $Family
    with
        $ClassFamilyOverride<
          MoreReviews,
          MoreReviewsState,
          MoreReviewsState,
          MoreReviewsState,
          String
        > {
  MoreReviewsFamily._()
    : super(
        retry: null,
        name: r'moreReviewsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Reads on in a product's reviews. Starts again when the first page does:
  /// another order or filter, or a review written meanwhile.

  MoreReviewsProvider call(String productId) =>
      MoreReviewsProvider._(argument: productId, from: this);

  @override
  String toString() => r'moreReviewsProvider';
}

/// Reads on in a product's reviews. Starts again when the first page does:
/// another order or filter, or a review written meanwhile.

abstract class _$MoreReviews extends $Notifier<MoreReviewsState> {
  late final _$args = ref.$arg as String;
  String get productId => _$args;

  MoreReviewsState build(String productId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MoreReviewsState, MoreReviewsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MoreReviewsState, MoreReviewsState>,
              MoreReviewsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Which of a product's reviews come first.

@ProviderFor(ProductReviewOrder)
final productReviewOrderProvider = ProductReviewOrderFamily._();

/// Which of a product's reviews come first.
final class ProductReviewOrderProvider
    extends $NotifierProvider<ProductReviewOrder, ReviewOrder> {
  /// Which of a product's reviews come first.
  ProductReviewOrderProvider._({
    required ProductReviewOrderFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productReviewOrderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productReviewOrderHash();

  @override
  String toString() {
    return r'productReviewOrderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ProductReviewOrder create() => ProductReviewOrder();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReviewOrder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReviewOrder>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ProductReviewOrderProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productReviewOrderHash() =>
    r'70212b1695c155062254ddf095098227ad968126';

/// Which of a product's reviews come first.

final class ProductReviewOrderFamily extends $Family
    with
        $ClassFamilyOverride<
          ProductReviewOrder,
          ReviewOrder,
          ReviewOrder,
          ReviewOrder,
          String
        > {
  ProductReviewOrderFamily._()
    : super(
        retry: null,
        name: r'productReviewOrderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Which of a product's reviews come first.

  ProductReviewOrderProvider call(String productId) =>
      ProductReviewOrderProvider._(argument: productId, from: this);

  @override
  String toString() => r'productReviewOrderProvider';
}

/// Which of a product's reviews come first.

abstract class _$ProductReviewOrder extends $Notifier<ReviewOrder> {
  late final _$args = ref.$arg as String;
  String get productId => _$args;

  ReviewOrder build(String productId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ReviewOrder, ReviewOrder>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ReviewOrder, ReviewOrder>,
              ReviewOrder,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Which of a product's reviews are shown.

@ProviderFor(ProductReviewFilter)
final productReviewFilterProvider = ProductReviewFilterFamily._();

/// Which of a product's reviews are shown.
final class ProductReviewFilterProvider
    extends $NotifierProvider<ProductReviewFilter, ReviewFilter> {
  /// Which of a product's reviews are shown.
  ProductReviewFilterProvider._({
    required ProductReviewFilterFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productReviewFilterProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productReviewFilterHash();

  @override
  String toString() {
    return r'productReviewFilterProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ProductReviewFilter create() => ProductReviewFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReviewFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReviewFilter>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ProductReviewFilterProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productReviewFilterHash() =>
    r'097d7e3d14977b1d006f742d30f4ab898d1a68cd';

/// Which of a product's reviews are shown.

final class ProductReviewFilterFamily extends $Family
    with
        $ClassFamilyOverride<
          ProductReviewFilter,
          ReviewFilter,
          ReviewFilter,
          ReviewFilter,
          String
        > {
  ProductReviewFilterFamily._()
    : super(
        retry: null,
        name: r'productReviewFilterProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Which of a product's reviews are shown.

  ProductReviewFilterProvider call(String productId) =>
      ProductReviewFilterProvider._(argument: productId, from: this);

  @override
  String toString() => r'productReviewFilterProvider';
}

/// Which of a product's reviews are shown.

abstract class _$ProductReviewFilter extends $Notifier<ReviewFilter> {
  late final _$args = ref.$arg as String;
  String get productId => _$args;

  ReviewFilter build(String productId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ReviewFilter, ReviewFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ReviewFilter, ReviewFilter>,
              ReviewFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(reviewEligibility)
final reviewEligibilityProvider = ReviewEligibilityFamily._();

final class ReviewEligibilityProvider
    extends
        $FunctionalProvider<
          AsyncValue<ReviewEligibilityModel>,
          ReviewEligibilityModel,
          FutureOr<ReviewEligibilityModel>
        >
    with
        $FutureModifier<ReviewEligibilityModel>,
        $FutureProvider<ReviewEligibilityModel> {
  ReviewEligibilityProvider._({
    required ReviewEligibilityFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'reviewEligibilityProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$reviewEligibilityHash();

  @override
  String toString() {
    return r'reviewEligibilityProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ReviewEligibilityModel> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ReviewEligibilityModel> create(Ref ref) {
    final argument = this.argument as String;
    return reviewEligibility(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ReviewEligibilityProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$reviewEligibilityHash() => r'05dc8f42f8bf7875f68dd5cb300ea894e496c387';

final class ReviewEligibilityFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ReviewEligibilityModel>, String> {
  ReviewEligibilityFamily._()
    : super(
        retry: null,
        name: r'reviewEligibilityProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ReviewEligibilityProvider call(String productId) =>
      ReviewEligibilityProvider._(argument: productId, from: this);

  @override
  String toString() => r'reviewEligibilityProvider';
}

@ProviderFor(notifications)
final notificationsProvider = NotificationsProvider._();

final class NotificationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<NotificationPageModel>,
          NotificationPageModel,
          FutureOr<NotificationPageModel>
        >
    with
        $FutureModifier<NotificationPageModel>,
        $FutureProvider<NotificationPageModel> {
  NotificationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationsHash();

  @$internal
  @override
  $FutureProviderElement<NotificationPageModel> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<NotificationPageModel> create(Ref ref) {
    return notifications(ref);
  }
}

String _$notificationsHash() => r'9ef3eba813b1f64186b68d8c66e9d1b677bfed5a';

/// The customer's support tickets, a page at a time.

@ProviderFor(SupportTickets)
final supportTicketsProvider = SupportTicketsProvider._();

/// The customer's support tickets, a page at a time.
final class SupportTicketsProvider
    extends
        $AsyncNotifierProvider<SupportTickets, PagedList<SupportTicketModel>> {
  /// The customer's support tickets, a page at a time.
  SupportTicketsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'supportTicketsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$supportTicketsHash();

  @$internal
  @override
  SupportTickets create() => SupportTickets();
}

String _$supportTicketsHash() => r'87f7d2b1116787109f0c174e3d900bc3b7ecb633';

/// The customer's support tickets, a page at a time.

abstract class _$SupportTickets
    extends $AsyncNotifier<PagedList<SupportTicketModel>> {
  FutureOr<PagedList<SupportTicketModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<SupportTicketModel>>,
              PagedList<SupportTicketModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<SupportTicketModel>>,
                PagedList<SupportTicketModel>
              >,
              AsyncValue<PagedList<SupportTicketModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The customer's refund requests, a page at a time. While one is being
/// processed and the page is open, the pages up to it are re-fetched every 10
/// seconds.

@ProviderFor(RefundRequests)
final refundRequestsProvider = RefundRequestsProvider._();

/// The customer's refund requests, a page at a time. While one is being
/// processed and the page is open, the pages up to it are re-fetched every 10
/// seconds.
final class RefundRequestsProvider
    extends
        $AsyncNotifierProvider<RefundRequests, PagedList<RefundRequestModel>> {
  /// The customer's refund requests, a page at a time. While one is being
  /// processed and the page is open, the pages up to it are re-fetched every 10
  /// seconds.
  RefundRequestsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'refundRequestsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$refundRequestsHash();

  @$internal
  @override
  RefundRequests create() => RefundRequests();
}

String _$refundRequestsHash() => r'a678e12917baa4f21400e2784c8803a00cef2995';

/// The customer's refund requests, a page at a time. While one is being
/// processed and the page is open, the pages up to it are re-fetched every 10
/// seconds.

abstract class _$RefundRequests
    extends $AsyncNotifier<PagedList<RefundRequestModel>> {
  FutureOr<PagedList<RefundRequestModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<RefundRequestModel>>,
              PagedList<RefundRequestModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<RefundRequestModel>>,
                PagedList<RefundRequestModel>
              >,
              AsyncValue<PagedList<RefundRequestModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(GrowthMutation)
final growthMutationProvider = GrowthMutationProvider._();

final class GrowthMutationProvider
    extends $NotifierProvider<GrowthMutation, GrowthMutationState> {
  GrowthMutationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'growthMutationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$growthMutationHash();

  @$internal
  @override
  GrowthMutation create() => GrowthMutation();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GrowthMutationState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GrowthMutationState>(value),
    );
  }
}

String _$growthMutationHash() => r'10f9d843ae335b61212786932689a00183b8c794';

abstract class _$GrowthMutation extends $Notifier<GrowthMutationState> {
  GrowthMutationState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<GrowthMutationState, GrowthMutationState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<GrowthMutationState, GrowthMutationState>,
              GrowthMutationState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(Coupon)
final couponProvider = CouponProvider._();

final class CouponProvider extends $NotifierProvider<Coupon, CouponState> {
  CouponProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'couponProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$couponHash();

  @$internal
  @override
  Coupon create() => Coupon();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CouponState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CouponState>(value),
    );
  }
}

String _$couponHash() => r'f1f1c835f241a872ebd0218fa99d986c16086512';

abstract class _$Coupon extends $Notifier<CouponState> {
  CouponState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CouponState, CouponState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CouponState, CouponState>,
              CouponState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
