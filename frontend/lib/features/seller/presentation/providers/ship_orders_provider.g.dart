// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ship_orders_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(shipOrdersRepository)
final shipOrdersRepositoryProvider = ShipOrdersRepositoryProvider._();

final class ShipOrdersRepositoryProvider
    extends
        $FunctionalProvider<
          ShipOrdersRepository,
          ShipOrdersRepository,
          ShipOrdersRepository
        >
    with $Provider<ShipOrdersRepository> {
  ShipOrdersRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shipOrdersRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shipOrdersRepositoryHash();

  @$internal
  @override
  $ProviderElement<ShipOrdersRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ShipOrdersRepository create(Ref ref) {
    return shipOrdersRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShipOrdersRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShipOrdersRepository>(value),
    );
  }
}

String _$shipOrdersRepositoryHash() =>
    r'b2400d10227195f8ce174e2cdf915e78daa466dd';

/// The orders of the shop that wait for a parcel.

@ProviderFor(ordersToShip)
final ordersToShipProvider = OrdersToShipProvider._();

/// The orders of the shop that wait for a parcel.

final class OrdersToShipProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<OrderToShip>>,
          List<OrderToShip>,
          FutureOr<List<OrderToShip>>
        >
    with
        $FutureModifier<List<OrderToShip>>,
        $FutureProvider<List<OrderToShip>> {
  /// The orders of the shop that wait for a parcel.
  OrdersToShipProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ordersToShipProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ordersToShipHash();

  @$internal
  @override
  $FutureProviderElement<List<OrderToShip>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<OrderToShip>> create(Ref ref) {
    return ordersToShip(ref);
  }
}

String _$ordersToShipHash() => r'a7f5172a543cc6f579fcb3fa11da19b76f5620be';

/// Ships many orders: nothing yet, what the check found, or what was shipped.
/// Loading and errors are those of the last step.

@ProviderFor(ShipOrders)
final shipOrdersProvider = ShipOrdersProvider._();

/// Ships many orders: nothing yet, what the check found, or what was shipped.
/// Loading and errors are those of the last step.
final class ShipOrdersProvider
    extends $AsyncNotifierProvider<ShipOrders, ShipOrdersResult?> {
  /// Ships many orders: nothing yet, what the check found, or what was shipped.
  /// Loading and errors are those of the last step.
  ShipOrdersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shipOrdersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shipOrdersHash();

  @$internal
  @override
  ShipOrders create() => ShipOrders();
}

String _$shipOrdersHash() => r'5206b652aca2638387cf4f35105cf7e1e7543b06';

/// Ships many orders: nothing yet, what the check found, or what was shipped.
/// Loading and errors are those of the last step.

abstract class _$ShipOrders extends $AsyncNotifier<ShipOrdersResult?> {
  FutureOr<ShipOrdersResult?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<ShipOrdersResult?>, ShipOrdersResult?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ShipOrdersResult?>, ShipOrdersResult?>,
              AsyncValue<ShipOrdersResult?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
