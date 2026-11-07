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
    extends $FunctionalProvider<GrowthRepository, GrowthRepository, GrowthRepository>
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

final class WishlistProvider extends $FunctionalProvider<AsyncValue<List<ProductModel>>,
        List<ProductModel>, FutureOr<List<ProductModel>>>
    with $FutureModifier<List<ProductModel>>, $FutureProvider<List<ProductModel>> {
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
  $FutureProviderElement<List<ProductModel>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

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
  WishlistStatusProvider._(
      {required WishlistStatusFamily super.from, required String super.argument})
      : super(
          retry: null,
          name: r'wishlistStatusProvider',
          isAutoDispose: false,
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
    return wishlistStatus(
      ref,
      argument,
    );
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

String _$wishlistStatusHash() => r'43877fd1f702bc44e4b047873510443dd4c152db';

final class WishlistStatusFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<bool>, String> {
  WishlistStatusFamily._()
      : super(
          retry: null,
          name: r'wishlistStatusProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: false,
        );

  WishlistStatusProvider call(
    String productId,
  ) =>
      WishlistStatusProvider._(argument: productId, from: this);

  @override
  String toString() => r'wishlistStatusProvider';
}

@ProviderFor(recentlyViewed)
final recentlyViewedProvider = RecentlyViewedProvider._();

final class RecentlyViewedProvider extends $FunctionalProvider<AsyncValue<List<ProductModel>>,
        List<ProductModel>, FutureOr<List<ProductModel>>>
    with $FutureModifier<List<ProductModel>>, $FutureProvider<List<ProductModel>> {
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
  $FutureProviderElement<List<ProductModel>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductModel>> create(Ref ref) {
    return recentlyViewed(ref);
  }
}

String _$recentlyViewedHash() => r'b2268be35a1eaaf7b7a6f5176f5c03a068a094d0';

@ProviderFor(reviews)
final reviewsProvider = ReviewsFamily._();

final class ReviewsProvider extends $FunctionalProvider<AsyncValue<ReviewPageModel>,
        ReviewPageModel, FutureOr<ReviewPageModel>>
    with $FutureModifier<ReviewPageModel>, $FutureProvider<ReviewPageModel> {
  ReviewsProvider._({required ReviewsFamily super.from, required String super.argument})
      : super(
          retry: null,
          name: r'reviewsProvider',
          isAutoDispose: false,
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
  $FutureProviderElement<ReviewPageModel> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<ReviewPageModel> create(Ref ref) {
    final argument = this.argument as String;
    return reviews(
      ref,
      argument,
    );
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

String _$reviewsHash() => r'26abce21399a5394f92204aaa26f3ac88502b0aa';

final class ReviewsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ReviewPageModel>, String> {
  ReviewsFamily._()
      : super(
          retry: null,
          name: r'reviewsProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: false,
        );

  ReviewsProvider call(
    String productId,
  ) =>
      ReviewsProvider._(argument: productId, from: this);

  @override
  String toString() => r'reviewsProvider';
}

@ProviderFor(reviewEligibility)
final reviewEligibilityProvider = ReviewEligibilityFamily._();

final class ReviewEligibilityProvider extends $FunctionalProvider<
        AsyncValue<ReviewEligibilityModel>,
        ReviewEligibilityModel,
        FutureOr<ReviewEligibilityModel>>
    with $FutureModifier<ReviewEligibilityModel>, $FutureProvider<ReviewEligibilityModel> {
  ReviewEligibilityProvider._(
      {required ReviewEligibilityFamily super.from, required String super.argument})
      : super(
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
  $FutureProviderElement<ReviewEligibilityModel> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<ReviewEligibilityModel> create(Ref ref) {
    final argument = this.argument as String;
    return reviewEligibility(
      ref,
      argument,
    );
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

  ReviewEligibilityProvider call(
    String productId,
  ) =>
      ReviewEligibilityProvider._(argument: productId, from: this);

  @override
  String toString() => r'reviewEligibilityProvider';
}

@ProviderFor(notifications)
final notificationsProvider = NotificationsProvider._();

final class NotificationsProvider extends $FunctionalProvider<AsyncValue<NotificationPageModel>,
        NotificationPageModel, FutureOr<NotificationPageModel>>
    with $FutureModifier<NotificationPageModel>, $FutureProvider<NotificationPageModel> {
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
  $FutureProviderElement<NotificationPageModel> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<NotificationPageModel> create(Ref ref) {
    return notifications(ref);
  }
}

String _$notificationsHash() => r'6861f5caa64bc2e4d9c2228f01c3ddb9f522d069';

@ProviderFor(supportTickets)
final supportTicketsProvider = SupportTicketsProvider._();

final class SupportTicketsProvider extends $FunctionalProvider<AsyncValue<List<SupportTicketModel>>,
        List<SupportTicketModel>, FutureOr<List<SupportTicketModel>>>
    with $FutureModifier<List<SupportTicketModel>>, $FutureProvider<List<SupportTicketModel>> {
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
  $FutureProviderElement<List<SupportTicketModel>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<SupportTicketModel>> create(Ref ref) {
    return supportTickets(ref);
  }
}

String _$supportTicketsHash() => r'dfabcfcdaf8e352c4df5c2a878c42412ba1a206f';

@ProviderFor(refundRequests)
final refundRequestsProvider = RefundRequestsProvider._();

final class RefundRequestsProvider extends $FunctionalProvider<AsyncValue<List<RefundRequestModel>>,
        List<RefundRequestModel>, FutureOr<List<RefundRequestModel>>>
    with $FutureModifier<List<RefundRequestModel>>, $FutureProvider<List<RefundRequestModel>> {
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
  $FutureProviderElement<List<RefundRequestModel>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<RefundRequestModel>> create(Ref ref) {
    return refundRequests(ref);
  }
}

String _$refundRequestsHash() => r'aabc71d8a3e726e0ed0c11e9159c807a326a1dc2';

@ProviderFor(GrowthMutation)
final growthMutationProvider = GrowthMutationProvider._();

final class GrowthMutationProvider extends $NotifierProvider<GrowthMutation, GrowthMutationState> {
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

String _$growthMutationHash() => r'b99f8ab3e027677ff318d4c1272be20847d727aa';

abstract class _$GrowthMutation extends $Notifier<GrowthMutationState> {
  GrowthMutationState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<GrowthMutationState, GrowthMutationState>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<GrowthMutationState, GrowthMutationState>,
        GrowthMutationState,
        Object?,
        Object?>;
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

String _$couponHash() => r'e7f604398591f51a0d616ed931f5f467d1159bfe';

abstract class _$Coupon extends $Notifier<CouponState> {
  CouponState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CouponState, CouponState>;
    final element = ref.element as $ClassProviderElement<AnyNotifier<CouponState, CouponState>,
        CouponState, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}
