// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wishlist_share_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(wishlistShareRepository)
final wishlistShareRepositoryProvider = WishlistShareRepositoryProvider._();

final class WishlistShareRepositoryProvider
    extends
        $FunctionalProvider<
          WishlistShareRepository,
          WishlistShareRepository,
          WishlistShareRepository
        >
    with $Provider<WishlistShareRepository> {
  WishlistShareRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'wishlistShareRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$wishlistShareRepositoryHash();

  @$internal
  @override
  $ProviderElement<WishlistShareRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WishlistShareRepository create(Ref ref) {
    return wishlistShareRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WishlistShareRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WishlistShareRepository>(value),
    );
  }
}

String _$wishlistShareRepositoryHash() =>
    r'31bd66688bcf6836f6924e0924402307139e64cc';

/// The code of the customer's own link, null while the wishlist is private.

@ProviderFor(WishlistShare)
final wishlistShareProvider = WishlistShareProvider._();

/// The code of the customer's own link, null while the wishlist is private.
final class WishlistShareProvider
    extends $AsyncNotifierProvider<WishlistShare, String?> {
  /// The code of the customer's own link, null while the wishlist is private.
  WishlistShareProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'wishlistShareProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$wishlistShareHash();

  @$internal
  @override
  WishlistShare create() => WishlistShare();
}

String _$wishlistShareHash() => r'50e8aaaf2107e2b0c788b2b79b951c3fac7e870b';

/// The code of the customer's own link, null while the wishlist is private.

abstract class _$WishlistShare extends $AsyncNotifier<String?> {
  FutureOr<String?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<String?>, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<String?>, String?>,
              AsyncValue<String?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The products behind somebody's link.

@ProviderFor(sharedWishlist)
final sharedWishlistProvider = SharedWishlistFamily._();

/// The products behind somebody's link.

final class SharedWishlistProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProductModel>>,
          List<ProductModel>,
          FutureOr<List<ProductModel>>
        >
    with
        $FutureModifier<List<ProductModel>>,
        $FutureProvider<List<ProductModel>> {
  /// The products behind somebody's link.
  SharedWishlistProvider._({
    required SharedWishlistFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'sharedWishlistProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$sharedWishlistHash();

  @override
  String toString() {
    return r'sharedWishlistProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<ProductModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductModel>> create(Ref ref) {
    final argument = this.argument as String;
    return sharedWishlist(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SharedWishlistProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$sharedWishlistHash() => r'9d94158c00b2f4a4ca65058023c71e7da5b93ce4';

/// The products behind somebody's link.

final class SharedWishlistFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ProductModel>>, String> {
  SharedWishlistFamily._()
    : super(
        retry: null,
        name: r'sharedWishlistProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The products behind somebody's link.

  SharedWishlistProvider call(String code) =>
      SharedWishlistProvider._(argument: code, from: this);

  @override
  String toString() => r'sharedWishlistProvider';
}
