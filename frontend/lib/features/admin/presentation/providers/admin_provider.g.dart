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

@ProviderFor(adminUsers)
final adminUsersProvider = AdminUsersProvider._();

final class AdminUsersProvider extends $FunctionalProvider<AsyncValue<List<UserModel>>,
        List<UserModel>, FutureOr<List<UserModel>>>
    with $FutureModifier<List<UserModel>>, $FutureProvider<List<UserModel>> {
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
  $FutureProviderElement<List<UserModel>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<UserModel>> create(Ref ref) {
    return adminUsers(ref);
  }
}

String _$adminUsersHash() => r'216f70d1915919c9234831458e79519be93195c0';

@ProviderFor(adminProducts)
final adminProductsProvider = AdminProductsProvider._();

final class AdminProductsProvider extends $FunctionalProvider<AsyncValue<List<ProductModel>>,
        List<ProductModel>, FutureOr<List<ProductModel>>>
    with $FutureModifier<List<ProductModel>>, $FutureProvider<List<ProductModel>> {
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
  $FutureProviderElement<List<ProductModel>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductModel>> create(Ref ref) {
    return adminProducts(ref);
  }
}

String _$adminProductsHash() => r'2bc52ba1c592aa4689008ef9bcc7a44fa93806fe';

@ProviderFor(adminOrders)
final adminOrdersProvider = AdminOrdersProvider._();

final class AdminOrdersProvider extends $FunctionalProvider<AsyncValue<List<OrderModel>>,
        List<OrderModel>, FutureOr<List<OrderModel>>>
    with $FutureModifier<List<OrderModel>>, $FutureProvider<List<OrderModel>> {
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
  $FutureProviderElement<List<OrderModel>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<OrderModel>> create(Ref ref) {
    return adminOrders(ref);
  }
}

String _$adminOrdersHash() => r'42d3aac3fc80588e3181950b77a7fc28cd1504f8';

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
