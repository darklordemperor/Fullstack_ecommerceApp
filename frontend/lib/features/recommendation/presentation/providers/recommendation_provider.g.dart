// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recommendation_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(recommendationRepository)
final recommendationRepositoryProvider = RecommendationRepositoryProvider._();

final class RecommendationRepositoryProvider
    extends
        $FunctionalProvider<
          RecommendationRepository,
          RecommendationRepository,
          RecommendationRepository
        >
    with $Provider<RecommendationRepository> {
  RecommendationRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recommendationRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recommendationRepositoryHash();

  @$internal
  @override
  $ProviderElement<RecommendationRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RecommendationRepository create(Ref ref) {
    return recommendationRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecommendationRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecommendationRepository>(value),
    );
  }
}

String _$recommendationRepositoryHash() =>
    r'4347520084b2773871164f51bf828edb0f33107a';

@ProviderFor(relatedProducts)
final relatedProductsProvider = RelatedProductsFamily._();

final class RelatedProductsProvider
    extends
        $FunctionalProvider<
          AsyncValue<RelatedProducts>,
          RelatedProducts,
          FutureOr<RelatedProducts>
        >
    with $FutureModifier<RelatedProducts>, $FutureProvider<RelatedProducts> {
  RelatedProductsProvider._({
    required RelatedProductsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'relatedProductsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$relatedProductsHash();

  @override
  String toString() {
    return r'relatedProductsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<RelatedProducts> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RelatedProducts> create(Ref ref) {
    final argument = this.argument as String;
    return relatedProducts(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RelatedProductsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$relatedProductsHash() => r'3c4e9fba230ab3556e734dae939ceaf42aaf90fc';

final class RelatedProductsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<RelatedProducts>, String> {
  RelatedProductsFamily._()
    : super(
        retry: null,
        name: r'relatedProductsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  RelatedProductsProvider call(String productId) =>
      RelatedProductsProvider._(argument: productId, from: this);

  @override
  String toString() => r'relatedProductsProvider';
}

/// Suggestions for the home page. They change when the page is refreshed or
/// opened again, not under the user's finger after every viewed product.

@ProviderFor(recommendations)
final recommendationsProvider = RecommendationsProvider._();

/// Suggestions for the home page. They change when the page is refreshed or
/// opened again, not under the user's finger after every viewed product.

final class RecommendationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProductModel>>,
          List<ProductModel>,
          FutureOr<List<ProductModel>>
        >
    with
        $FutureModifier<List<ProductModel>>,
        $FutureProvider<List<ProductModel>> {
  /// Suggestions for the home page. They change when the page is refreshed or
  /// opened again, not under the user's finger after every viewed product.
  RecommendationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recommendationsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recommendationsHash();

  @$internal
  @override
  $FutureProviderElement<List<ProductModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductModel>> create(Ref ref) {
    return recommendations(ref);
  }
}

String _$recommendationsHash() => r'153f4a83b46a29ed0bd5ee9857560ea73079f766';
