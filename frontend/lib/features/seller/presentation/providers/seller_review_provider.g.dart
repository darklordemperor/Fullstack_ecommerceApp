// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'seller_review_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(sellerReviewRepository)
final sellerReviewRepositoryProvider = SellerReviewRepositoryProvider._();

final class SellerReviewRepositoryProvider
    extends
        $FunctionalProvider<
          SellerReviewRepository,
          SellerReviewRepository,
          SellerReviewRepository
        >
    with $Provider<SellerReviewRepository> {
  SellerReviewRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sellerReviewRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sellerReviewRepositoryHash();

  @$internal
  @override
  $ProviderElement<SellerReviewRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SellerReviewRepository create(Ref ref) {
    return sellerReviewRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SellerReviewRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SellerReviewRepository>(value),
    );
  }
}

String _$sellerReviewRepositoryHash() =>
    r'b5d51c45e94ca410ad2f675bf77dc0a55430d4f0';

/// Whether the reviews tab shows only reviews that wait for a reply.

@ProviderFor(UnrepliedReviewsOnly)
final unrepliedReviewsOnlyProvider = UnrepliedReviewsOnlyProvider._();

/// Whether the reviews tab shows only reviews that wait for a reply.
final class UnrepliedReviewsOnlyProvider
    extends $NotifierProvider<UnrepliedReviewsOnly, bool> {
  /// Whether the reviews tab shows only reviews that wait for a reply.
  UnrepliedReviewsOnlyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unrepliedReviewsOnlyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unrepliedReviewsOnlyHash();

  @$internal
  @override
  UnrepliedReviewsOnly create() => UnrepliedReviewsOnly();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$unrepliedReviewsOnlyHash() =>
    r'1aa605543427e1a828c4d7374aafcd47c366207a';

/// Whether the reviews tab shows only reviews that wait for a reply.

abstract class _$UnrepliedReviewsOnly extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Reviews of the signed-in seller's products, a page at a time.

@ProviderFor(SellerReviews)
final sellerReviewsProvider = SellerReviewsProvider._();

/// Reviews of the signed-in seller's products, a page at a time.
final class SellerReviewsProvider
    extends $AsyncNotifierProvider<SellerReviews, PagedList<ReviewModel>> {
  /// Reviews of the signed-in seller's products, a page at a time.
  SellerReviewsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sellerReviewsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sellerReviewsHash();

  @$internal
  @override
  SellerReviews create() => SellerReviews();
}

String _$sellerReviewsHash() => r'5a478527674701f809a72be965efabdd5f033292';

/// Reviews of the signed-in seller's products, a page at a time.

abstract class _$SellerReviews extends $AsyncNotifier<PagedList<ReviewModel>> {
  FutureOr<PagedList<ReviewModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<PagedList<ReviewModel>>, PagedList<ReviewModel>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<ReviewModel>>,
                PagedList<ReviewModel>
              >,
              AsyncValue<PagedList<ReviewModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Saves and removes replies, one at a time. The state is whether one runs.

@ProviderFor(ReviewReplies)
final reviewRepliesProvider = ReviewRepliesProvider._();

/// Saves and removes replies, one at a time. The state is whether one runs.
final class ReviewRepliesProvider
    extends $NotifierProvider<ReviewReplies, bool> {
  /// Saves and removes replies, one at a time. The state is whether one runs.
  ReviewRepliesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reviewRepliesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reviewRepliesHash();

  @$internal
  @override
  ReviewReplies create() => ReviewReplies();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$reviewRepliesHash() => r'3b94ce2d7e3e9dea4a701f6951af8e9235bc8474';

/// Saves and removes replies, one at a time. The state is whether one runs.

abstract class _$ReviewReplies extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
