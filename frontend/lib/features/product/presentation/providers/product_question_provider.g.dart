// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_question_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(productQuestionRepository)
final productQuestionRepositoryProvider = ProductQuestionRepositoryProvider._();

final class ProductQuestionRepositoryProvider
    extends
        $FunctionalProvider<
          ProductQuestionRepository,
          ProductQuestionRepository,
          ProductQuestionRepository
        >
    with $Provider<ProductQuestionRepository> {
  ProductQuestionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productQuestionRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productQuestionRepositoryHash();

  @$internal
  @override
  $ProviderElement<ProductQuestionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ProductQuestionRepository create(Ref ref) {
    return productQuestionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProductQuestionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProductQuestionRepository>(value),
    );
  }
}

String _$productQuestionRepositoryHash() =>
    r'a11248216aad611e99ccd0e4a50b6b924c80e144';

/// A product's public questions, a page at a time, newest first.

@ProviderFor(ProductQuestions)
final productQuestionsProvider = ProductQuestionsFamily._();

/// A product's public questions, a page at a time, newest first.
final class ProductQuestionsProvider
    extends
        $AsyncNotifierProvider<
          ProductQuestions,
          PagedList<ProductQuestionModel>
        > {
  /// A product's public questions, a page at a time, newest first.
  ProductQuestionsProvider._({
    required ProductQuestionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'productQuestionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$productQuestionsHash();

  @override
  String toString() {
    return r'productQuestionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ProductQuestions create() => ProductQuestions();

  @override
  bool operator ==(Object other) {
    return other is ProductQuestionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$productQuestionsHash() => r'd24e946fa0e3d2d8a6a488df62410373abe4ae66';

/// A product's public questions, a page at a time, newest first.

final class ProductQuestionsFamily extends $Family
    with
        $ClassFamilyOverride<
          ProductQuestions,
          AsyncValue<PagedList<ProductQuestionModel>>,
          PagedList<ProductQuestionModel>,
          FutureOr<PagedList<ProductQuestionModel>>,
          String
        > {
  ProductQuestionsFamily._()
    : super(
        retry: null,
        name: r'productQuestionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A product's public questions, a page at a time, newest first.

  ProductQuestionsProvider call(String productId) =>
      ProductQuestionsProvider._(argument: productId, from: this);

  @override
  String toString() => r'productQuestionsProvider';
}

/// A product's public questions, a page at a time, newest first.

abstract class _$ProductQuestions
    extends $AsyncNotifier<PagedList<ProductQuestionModel>> {
  late final _$args = ref.$arg as String;
  String get productId => _$args;

  FutureOr<PagedList<ProductQuestionModel>> build(String productId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<ProductQuestionModel>>,
              PagedList<ProductQuestionModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<ProductQuestionModel>>,
                PagedList<ProductQuestionModel>
              >,
              AsyncValue<PagedList<ProductQuestionModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Questions on the signed-in seller's products, unanswered first.

@ProviderFor(SellerQuestions)
final sellerQuestionsProvider = SellerQuestionsProvider._();

/// Questions on the signed-in seller's products, unanswered first.
final class SellerQuestionsProvider
    extends
        $AsyncNotifierProvider<
          SellerQuestions,
          PagedList<ProductQuestionModel>
        > {
  /// Questions on the signed-in seller's products, unanswered first.
  SellerQuestionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sellerQuestionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sellerQuestionsHash();

  @$internal
  @override
  SellerQuestions create() => SellerQuestions();
}

String _$sellerQuestionsHash() => r'bd321a563137aa75285867811e2d10d51527df96';

/// Questions on the signed-in seller's products, unanswered first.

abstract class _$SellerQuestions
    extends $AsyncNotifier<PagedList<ProductQuestionModel>> {
  FutureOr<PagedList<ProductQuestionModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<ProductQuestionModel>>,
              PagedList<ProductQuestionModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<ProductQuestionModel>>,
                PagedList<ProductQuestionModel>
              >,
              AsyncValue<PagedList<ProductQuestionModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(ProductQuestionMutation)
final productQuestionMutationProvider = ProductQuestionMutationProvider._();

final class ProductQuestionMutationProvider
    extends
        $NotifierProvider<
          ProductQuestionMutation,
          ProductQuestionMutationState
        > {
  ProductQuestionMutationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productQuestionMutationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productQuestionMutationHash();

  @$internal
  @override
  ProductQuestionMutation create() => ProductQuestionMutation();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProductQuestionMutationState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProductQuestionMutationState>(value),
    );
  }
}

String _$productQuestionMutationHash() =>
    r'5937d56b8ad03e58b70cffe08b8817aedab24828';

abstract class _$ProductQuestionMutation
    extends $Notifier<ProductQuestionMutationState> {
  ProductQuestionMutationState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<ProductQuestionMutationState, ProductQuestionMutationState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ProductQuestionMutationState,
                ProductQuestionMutationState
              >,
              ProductQuestionMutationState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
