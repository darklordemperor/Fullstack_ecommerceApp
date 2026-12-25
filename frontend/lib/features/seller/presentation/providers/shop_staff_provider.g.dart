// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shop_staff_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(shopStaffRepository)
final shopStaffRepositoryProvider = ShopStaffRepositoryProvider._();

final class ShopStaffRepositoryProvider
    extends
        $FunctionalProvider<
          ShopStaffRepository,
          ShopStaffRepository,
          ShopStaffRepository
        >
    with $Provider<ShopStaffRepository> {
  ShopStaffRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shopStaffRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shopStaffRepositoryHash();

  @$internal
  @override
  $ProviderElement<ShopStaffRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ShopStaffRepository create(Ref ref) {
    return shopStaffRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShopStaffRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShopStaffRepository>(value),
    );
  }
}

String _$shopStaffRepositoryHash() =>
    r'380f60c4f52d315f3a7d1bf72208f98983101baa';

/// The shop the signed-in user works for. Sellers and admins cannot be staff,
/// so nothing is asked for them.

@ProviderFor(MyShopWork)
final myShopWorkProvider = MyShopWorkProvider._();

/// The shop the signed-in user works for. Sellers and admins cannot be staff,
/// so nothing is asked for them.
final class MyShopWorkProvider
    extends $AsyncNotifierProvider<MyShopWork, ShopWork> {
  /// The shop the signed-in user works for. Sellers and admins cannot be staff,
  /// so nothing is asked for them.
  MyShopWorkProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'myShopWorkProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myShopWorkHash();

  @$internal
  @override
  MyShopWork create() => MyShopWork();
}

String _$myShopWorkHash() => r'209f18346134eb43612ac3698c2ac3ca2262d40e';

/// The shop the signed-in user works for. Sellers and admins cannot be staff,
/// so nothing is asked for them.

abstract class _$MyShopWork extends $AsyncNotifier<ShopWork> {
  FutureOr<ShopWork> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ShopWork>, ShopWork>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ShopWork>, ShopWork>,
              AsyncValue<ShopWork>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The people who work for the signed-in seller's shop.

@ProviderFor(ShopStaffList)
final shopStaffListProvider = ShopStaffListProvider._();

/// The people who work for the signed-in seller's shop.
final class ShopStaffListProvider
    extends $AsyncNotifierProvider<ShopStaffList, List<ShopStaffMember>> {
  /// The people who work for the signed-in seller's shop.
  ShopStaffListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shopStaffListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shopStaffListHash();

  @$internal
  @override
  ShopStaffList create() => ShopStaffList();
}

String _$shopStaffListHash() => r'9cf5e6955f8859630696f3f3a2fcc036b879742f';

/// The people who work for the signed-in seller's shop.

abstract class _$ShopStaffList extends $AsyncNotifier<List<ShopStaffMember>> {
  FutureOr<List<ShopStaffMember>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<ShopStaffMember>>, List<ShopStaffMember>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<ShopStaffMember>>,
                List<ShopStaffMember>
              >,
              AsyncValue<List<ShopStaffMember>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// What staff did for the shop, a page at a time.

@ProviderFor(StaffActivityLog)
final staffActivityLogProvider = StaffActivityLogProvider._();

/// What staff did for the shop, a page at a time.
final class StaffActivityLogProvider
    extends $AsyncNotifierProvider<StaffActivityLog, PagedList<StaffActivity>> {
  /// What staff did for the shop, a page at a time.
  StaffActivityLogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'staffActivityLogProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$staffActivityLogHash();

  @$internal
  @override
  StaffActivityLog create() => StaffActivityLog();
}

String _$staffActivityLogHash() => r'59b3039ff4a805b9a767c7653b0401b1698a9d4b';

/// What staff did for the shop, a page at a time.

abstract class _$StaffActivityLog
    extends $AsyncNotifier<PagedList<StaffActivity>> {
  FutureOr<PagedList<StaffActivity>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<StaffActivity>>,
              PagedList<StaffActivity>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<StaffActivity>>,
                PagedList<StaffActivity>
              >,
              AsyncValue<PagedList<StaffActivity>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
