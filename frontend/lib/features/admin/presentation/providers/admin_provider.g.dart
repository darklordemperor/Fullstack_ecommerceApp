// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(adminRepository)
final adminRepositoryProvider = AdminRepositoryProvider._();

final class AdminRepositoryProvider extends $FunctionalProvider<AdminRepository,
    AdminRepository, AdminRepository> with $Provider<AdminRepository> {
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

final class AdminStatsProvider extends $FunctionalProvider<
        AsyncValue<Map<String, dynamic>>,
        Map<String, dynamic>,
        FutureOr<Map<String, dynamic>>>
    with
        $FutureModifier<Map<String, dynamic>>,
        $FutureProvider<Map<String, dynamic>> {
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
  $FutureProviderElement<Map<String, dynamic>> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, dynamic>> create(Ref ref) {
    return adminStats(ref);
  }
}

String _$adminStatsHash() => r'73d948374fa8be7af98d4cfc1d12801936cbc024';

/// The search applied on the server to every admin list; blank lists all.

@ProviderFor(AdminSearch)
final adminSearchProvider = AdminSearchProvider._();

/// The search applied on the server to every admin list; blank lists all.
final class AdminSearchProvider extends $NotifierProvider<AdminSearch, String> {
  /// The search applied on the server to every admin list; blank lists all.
  AdminSearchProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'adminSearchProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$adminSearchHash();

  @$internal
  @override
  AdminSearch create() => AdminSearch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String>(value),
    );
  }
}

String _$adminSearchHash() => r'0aefea6f34f9a83b58f2f72732cea7e5fc15e3e1';

/// The search applied on the server to every admin list; blank lists all.

abstract class _$AdminSearch extends $Notifier<String> {
  String build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String, String>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<String, String>, String, Object?, Object?>;
    return element.handleCreate(ref, build);
  }
}

/// The account status the admin user list is narrowed to on the server.

@ProviderFor(AdminUserStatusFilter)
final adminUserStatusFilterProvider = AdminUserStatusFilterProvider._();

/// The account status the admin user list is narrowed to on the server.
final class AdminUserStatusFilterProvider
    extends $NotifierProvider<AdminUserStatusFilter, AdminUserStatus> {
  /// The account status the admin user list is narrowed to on the server.
  AdminUserStatusFilterProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'adminUserStatusFilterProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$adminUserStatusFilterHash();

  @$internal
  @override
  AdminUserStatusFilter create() => AdminUserStatusFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AdminUserStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AdminUserStatus>(value),
    );
  }
}

String _$adminUserStatusFilterHash() =>
    r'e60d56c1e851d08d0f07efddf0a7935ce6d342ea';

/// The account status the admin user list is narrowed to on the server.

abstract class _$AdminUserStatusFilter extends $Notifier<AdminUserStatus> {
  AdminUserStatus build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AdminUserStatus, AdminUserStatus>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AdminUserStatus, AdminUserStatus>,
        AdminUserStatus,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Every account matching the admin search and status, a page at a time.

@ProviderFor(AdminUsers)
final adminUsersProvider = AdminUsersProvider._();

/// Every account matching the admin search and status, a page at a time.
final class AdminUsersProvider
    extends $AsyncNotifierProvider<AdminUsers, PagedList<UserModel>> {
  /// Every account matching the admin search and status, a page at a time.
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

String _$adminUsersHash() => r'a5c501dc48d6798406aa769b1f55e8751bbf0bb0';

/// Every account matching the admin search and status, a page at a time.

abstract class _$AdminUsers extends $AsyncNotifier<PagedList<UserModel>> {
  FutureOr<PagedList<UserModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref
        as $Ref<AsyncValue<PagedList<UserModel>>, PagedList<UserModel>>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncValue<PagedList<UserModel>>, PagedList<UserModel>>,
        AsyncValue<PagedList<UserModel>>,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Every product matching the admin search, a page at a time.

@ProviderFor(AdminProducts)
final adminProductsProvider = AdminProductsProvider._();

/// Every product matching the admin search, a page at a time.
final class AdminProductsProvider
    extends $AsyncNotifierProvider<AdminProducts, PagedList<ProductModel>> {
  /// Every product matching the admin search, a page at a time.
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

String _$adminProductsHash() => r'6b7f550b59fb5f3b53ee400cc9564e737b7baf4f';

/// Every product matching the admin search, a page at a time.

abstract class _$AdminProducts extends $AsyncNotifier<PagedList<ProductModel>> {
  FutureOr<PagedList<ProductModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref
        as $Ref<AsyncValue<PagedList<ProductModel>>, PagedList<ProductModel>>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncValue<PagedList<ProductModel>>,
            PagedList<ProductModel>>,
        AsyncValue<PagedList<ProductModel>>,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

/// Every order matching the admin search, a page at a time.

@ProviderFor(AdminOrders)
final adminOrdersProvider = AdminOrdersProvider._();

/// Every order matching the admin search, a page at a time.
final class AdminOrdersProvider
    extends $AsyncNotifierProvider<AdminOrders, PagedList<OrderModel>> {
  /// Every order matching the admin search, a page at a time.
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

String _$adminOrdersHash() => r'e9bf33ba661f8a7bfee05cef1d4a7997c23b4a5d';

/// Every order matching the admin search, a page at a time.

abstract class _$AdminOrders extends $AsyncNotifier<PagedList<OrderModel>> {
  FutureOr<PagedList<OrderModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref
        as $Ref<AsyncValue<PagedList<OrderModel>>, PagedList<OrderModel>>;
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

final class AdminMutationProvider
    extends $NotifierProvider<AdminMutation, AdminMutationState> {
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
        AnyNotifier<AdminMutationState, AdminMutationState>,
        AdminMutationState,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}
