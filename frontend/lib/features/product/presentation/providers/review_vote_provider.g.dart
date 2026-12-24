// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_vote_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(reviewVoteRepository)
final reviewVoteRepositoryProvider = ReviewVoteRepositoryProvider._();

final class ReviewVoteRepositoryProvider
    extends
        $FunctionalProvider<
          ReviewVoteRepository,
          ReviewVoteRepository,
          ReviewVoteRepository
        >
    with $Provider<ReviewVoteRepository> {
  ReviewVoteRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reviewVoteRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reviewVoteRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReviewVoteRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReviewVoteRepository create(Ref ref) {
    return reviewVoteRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReviewVoteRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReviewVoteRepository>(value),
    );
  }
}

String _$reviewVoteRepositoryHash() =>
    r'9cc24fc3f56a1a34d16239b0596c436027a10103';

/// Reads the votes with every new list of reviews, and changes them at once:
/// a refused change is taken back and thrown.

@ProviderFor(HelpfulReviews)
final helpfulReviewsProvider = HelpfulReviewsFamily._();

/// Reads the votes with every new list of reviews, and changes them at once:
/// a refused change is taken back and thrown.
final class HelpfulReviewsProvider
    extends $AsyncNotifierProvider<HelpfulReviews, ReviewVotes> {
  /// Reads the votes with every new list of reviews, and changes them at once:
  /// a refused change is taken back and thrown.
  HelpfulReviewsProvider._({
    required HelpfulReviewsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'helpfulReviewsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$helpfulReviewsHash();

  @override
  String toString() {
    return r'helpfulReviewsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  HelpfulReviews create() => HelpfulReviews();

  @override
  bool operator ==(Object other) {
    return other is HelpfulReviewsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$helpfulReviewsHash() => r'79779ecb9acdfb8799d5bd0fbdc457537700828c';

/// Reads the votes with every new list of reviews, and changes them at once:
/// a refused change is taken back and thrown.

final class HelpfulReviewsFamily extends $Family
    with
        $ClassFamilyOverride<
          HelpfulReviews,
          AsyncValue<ReviewVotes>,
          ReviewVotes,
          FutureOr<ReviewVotes>,
          String
        > {
  HelpfulReviewsFamily._()
    : super(
        retry: null,
        name: r'helpfulReviewsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Reads the votes with every new list of reviews, and changes them at once:
  /// a refused change is taken back and thrown.

  HelpfulReviewsProvider call(String productId) =>
      HelpfulReviewsProvider._(argument: productId, from: this);

  @override
  String toString() => r'helpfulReviewsProvider';
}

/// Reads the votes with every new list of reviews, and changes them at once:
/// a refused change is taken back and thrown.

abstract class _$HelpfulReviews extends $AsyncNotifier<ReviewVotes> {
  late final _$args = ref.$arg as String;
  String get productId => _$args;

  FutureOr<ReviewVotes> build(String productId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ReviewVotes>, ReviewVotes>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ReviewVotes>, ReviewVotes>,
              AsyncValue<ReviewVotes>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
