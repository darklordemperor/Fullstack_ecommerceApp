// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shop_sections_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(shopSectionsRepository)
final shopSectionsRepositoryProvider = ShopSectionsRepositoryProvider._();

final class ShopSectionsRepositoryProvider
    extends
        $FunctionalProvider<
          ShopSectionsRepository,
          ShopSectionsRepository,
          ShopSectionsRepository
        >
    with $Provider<ShopSectionsRepository> {
  ShopSectionsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shopSectionsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shopSectionsRepositoryHash();

  @$internal
  @override
  $ProviderElement<ShopSectionsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ShopSectionsRepository create(Ref ref) {
    return shopSectionsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShopSectionsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShopSectionsRepository>(value),
    );
  }
}

String _$shopSectionsRepositoryHash() =>
    r'8eeec2657db28417b57cb75dcb9649a52577896b';

/// What a shop features on its page and its own sections.

@ProviderFor(shopSections)
final shopSectionsProvider = ShopSectionsFamily._();

/// What a shop features on its page and its own sections.

final class ShopSectionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ShopSectionsView>,
          ShopSectionsView,
          FutureOr<ShopSectionsView>
        >
    with $FutureModifier<ShopSectionsView>, $FutureProvider<ShopSectionsView> {
  /// What a shop features on its page and its own sections.
  ShopSectionsProvider._({
    required ShopSectionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'shopSectionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$shopSectionsHash();

  @override
  String toString() {
    return r'shopSectionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ShopSectionsView> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ShopSectionsView> create(Ref ref) {
    final argument = this.argument as String;
    return shopSections(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ShopSectionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$shopSectionsHash() => r'8caa91548797fe72c4412d1adf90607431295e52';

/// What a shop features on its page and its own sections.

final class ShopSectionsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ShopSectionsView>, String> {
  ShopSectionsFamily._()
    : super(
        retry: null,
        name: r'shopSectionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// What a shop features on its page and its own sections.

  ShopSectionsProvider call(String sellerKey) =>
      ShopSectionsProvider._(argument: sellerKey, from: this);

  @override
  String toString() => r'shopSectionsProvider';
}

/// How the signed-in seller arranges the shop's page.

@ProviderFor(MyShopSections)
final myShopSectionsProvider = MyShopSectionsProvider._();

/// How the signed-in seller arranges the shop's page.
final class MyShopSectionsProvider
    extends $AsyncNotifierProvider<MyShopSections, ShopSectionsModel> {
  /// How the signed-in seller arranges the shop's page.
  MyShopSectionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myShopSectionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myShopSectionsHash();

  @$internal
  @override
  MyShopSections create() => MyShopSections();
}

String _$myShopSectionsHash() => r'7043106ee2a5195bd34549ea52b245592f485e2a';

/// How the signed-in seller arranges the shop's page.

abstract class _$MyShopSections extends $AsyncNotifier<ShopSectionsModel> {
  FutureOr<ShopSectionsModel> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<ShopSectionsModel>, ShopSectionsModel>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ShopSectionsModel>, ShopSectionsModel>,
              AsyncValue<ShopSectionsModel>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
