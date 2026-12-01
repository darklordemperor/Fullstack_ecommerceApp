// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(adminRepository)
final adminRepositoryProvider = AdminRepositoryProvider._();

final class AdminRepositoryProvider
    extends $FunctionalProvider<AdminRepository, AdminRepository, AdminRepository>
    with $Provider<AdminRepository> {
  AdminRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'adminRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$adminRepositoryHash();

  @$internal
  @override
  $ProviderElement<AdminRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AdminRepository create(Ref ref) {
    return adminRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminRepository>(value),
    );
  }
}

String _$adminRepositoryHash() => r'1ec4ea352cf99d5ec926cd042a847b68d15efe35';

@ProviderFor(adminStats)
final adminStatsProvider = AdminStatsProvider._();

final class AdminStatsProvider extends $FunctionalProvider<AsyncValue<Map<String, dynamic>>,
        Map<String, dynamic>, FutureOr<Map<String, dynamic>>>
    with $FutureModifier<Map<String, dynamic>>, $FutureProvider<Map<String, dynamic>> {
  AdminStatsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'adminStatsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$adminStatsHash();

  @$internal
  @override
  $FutureProviderElement<Map<String, dynamic>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, dynamic>> create(Ref ref) {
    return adminStats(ref);
  }
}

String _$adminStatsHash() => r'73d948374fa8be7af98d4cfc1d12801936cbc024';

/// Every account, a page at a time.

@ProviderFor(AdminUsers)
final adminUsersProvider = AdminUsersProvider._();

/// Every account, a page at a time.
final class AdminUsersProvider extends $AsyncNotifierProvider<AdminUsers, PagedList<UserModel>> {
  /// Every account, a page at a time.
  AdminUsersProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'adminUsersProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$adminUsersHash();

  @$internal
  @override
  AdminUsers create() => AdminUsers();
}

String _$adminUsersHash() => r'd67459da8433119d22d5e5cd4e3adbffc8a0d0cd';

/// Every account, a page at a time.

abstract class _$AdminUsers extends $AsyncNotifier<PagedList<UserModel>> {
  FutureOr<PagedList<UserModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PagedList<UserModel>>, PagedList<UserModel>>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncValue<PagedList<UserModel>>, PagedList<UserModel>>,
        AsyncValue<PagedList<UserModel>>,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Every product, a page at a time.

@ProviderFor(AdminProducts)
final adminProductsProvider = AdminProductsProvider._();

/// Every product, a page at a time.
final class AdminProductsProvider
    extends $AsyncNotifierProvider<AdminProducts, PagedList<ProductModel>> {
  /// Every product, a page at a time.
  AdminProductsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'adminProductsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$adminProductsHash();

  @$internal
  @override
  AdminProducts create() => AdminProducts();
}

String _$adminProductsHash() => r'1b8584d400dd2618cc4a5798e350f0d084073152';

/// Every product, a page at a time.

abstract class _$AdminProducts extends $AsyncNotifier<PagedList<ProductModel>> {
  FutureOr<PagedList<ProductModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PagedList<ProductModel>>, PagedList<ProductModel>>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncValue<PagedList<ProductModel>>, PagedList<ProductModel>>,
        AsyncValue<PagedList<ProductModel>>,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Every order, a page at a time.

@ProviderFor(AdminOrders)
final adminOrdersProvider = AdminOrdersProvider._();

/// Every order, a page at a time.
final class AdminOrdersProvider extends $AsyncNotifierProvider<AdminOrders, PagedList<OrderModel>> {
  /// Every order, a page at a time.
  AdminOrdersProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'adminOrdersProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$adminOrdersHash();

  @$internal
  @override
  AdminOrders create() => AdminOrders();
}

String _$adminOrdersHash() => r'fc5d8b5483fc6feb8fb1fdc5f00045cb1664b17d';

/// Every order, a page at a time.

abstract class _$AdminOrders extends $AsyncNotifier<PagedList<OrderModel>> {
  FutureOr<PagedList<OrderModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<PagedList<OrderModel>>, PagedList<OrderModel>>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncValue<PagedList<OrderModel>>, PagedList<OrderModel>>,
        AsyncValue<PagedList<OrderModel>>,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(AdminMutation)
final adminMutationProvider = AdminMutationProvider._();

final class AdminMutationProvider extends $NotifierProvider<AdminMutation, AdminMutationState> {
  AdminMutationProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'adminMutationProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$adminMutationHash();

  @$internal
  @override
  AdminMutation create() => AdminMutation();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminMutationState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminMutationState>(value),
    );
  }
}

String _$adminMutationHash() => r'a06d6ac6851f84b43cfb43ed5019d0743d77fb59';

abstract class _$AdminMutation extends $Notifier<AdminMutationState> {
  AdminMutationState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AdminMutationState, AdminMutationState>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AdminMutationState, AdminMutationState>, AdminMutationState, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}
