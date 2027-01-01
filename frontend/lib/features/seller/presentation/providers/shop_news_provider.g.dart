// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shop_news_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(shopNewsRepository)
final shopNewsRepositoryProvider = ShopNewsRepositoryProvider._();

final class ShopNewsRepositoryProvider
    extends
        $FunctionalProvider<
          ShopNewsRepository,
          ShopNewsRepository,
          ShopNewsRepository
        >
    with $Provider<ShopNewsRepository> {
  ShopNewsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shopNewsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shopNewsRepositoryHash();

  @$internal
  @override
  $ProviderElement<ShopNewsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ShopNewsRepository create(Ref ref) {
    return shopNewsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShopNewsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShopNewsRepository>(value),
    );
  }
}

String _$shopNewsRepositoryHash() =>
    r'3c6e49d440a1afc17593ba8b818d267f32baddd3';

/// The latest messages on a shop's page.

@ProviderFor(shopNews)
final shopNewsProvider = ShopNewsFamily._();

/// The latest messages on a shop's page.

final class ShopNewsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ShopNews>>,
          List<ShopNews>,
          FutureOr<List<ShopNews>>
        >
    with $FutureModifier<List<ShopNews>>, $FutureProvider<List<ShopNews>> {
  /// The latest messages on a shop's page.
  ShopNewsProvider._({
    required ShopNewsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'shopNewsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$shopNewsHash();

  @override
  String toString() {
    return r'shopNewsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<ShopNews>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ShopNews>> create(Ref ref) {
    final argument = this.argument as String;
    return shopNews(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ShopNewsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$shopNewsHash() => r'1d89438b56b5d677e9928d099768dbb1464ec41b';

/// The latest messages on a shop's page.

final class ShopNewsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<ShopNews>>, String> {
  ShopNewsFamily._()
    : super(
        retry: null,
        name: r'shopNewsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The latest messages on a shop's page.

  ShopNewsProvider call(String sellerKey) =>
      ShopNewsProvider._(argument: sellerKey, from: this);

  @override
  String toString() => r'shopNewsProvider';
}

/// The signed-in seller's own messages.

@ProviderFor(MyShopNews)
final myShopNewsProvider = MyShopNewsProvider._();

/// The signed-in seller's own messages.
final class MyShopNewsProvider
    extends $AsyncNotifierProvider<MyShopNews, ShopNewsOverview> {
  /// The signed-in seller's own messages.
  MyShopNewsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'myShopNewsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myShopNewsHash();

  @$internal
  @override
  MyShopNews create() => MyShopNews();
}

String _$myShopNewsHash() => r'25a22dff3000f87776a7f02ad7fde383428fc838';

/// The signed-in seller's own messages.

abstract class _$MyShopNews extends $AsyncNotifier<ShopNewsOverview> {
  FutureOr<ShopNewsOverview> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<ShopNewsOverview>, ShopNewsOverview>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ShopNewsOverview>, ShopNewsOverview>,
              AsyncValue<ShopNewsOverview>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
