// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(orderRepository)
final orderRepositoryProvider = OrderRepositoryProvider._();

final class OrderRepositoryProvider
    extends
        $FunctionalProvider<OrderRepository, OrderRepository, OrderRepository>
    with $Provider<OrderRepository> {
  OrderRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'orderRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$orderRepositoryHash();

  @$internal
  @override
  $ProviderElement<OrderRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OrderRepository create(Ref ref) {
    return orderRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OrderRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OrderRepository>(value),
    );
  }
}

String _$orderRepositoryHash() => r'b1d8d98cae14777b4529bc087dd7eaba6fbbeb45';

/// What a customer, or a shop, looks for in their orders.

@ProviderFor(OrderListFilter)
final orderListFilterProvider = OrderListFilterFamily._();

/// What a customer, or a shop, looks for in their orders.
final class OrderListFilterProvider
    extends $NotifierProvider<OrderListFilter, OrderFilter> {
  /// What a customer, or a shop, looks for in their orders.
  OrderListFilterProvider._({
    required OrderListFilterFamily super.from,
    required OrderListSide super.argument,
  }) : super(
         retry: null,
         name: r'orderListFilterProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$orderListFilterHash();

  @override
  String toString() {
    return r'orderListFilterProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  OrderListFilter create() => OrderListFilter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OrderFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OrderFilter>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is OrderListFilterProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$orderListFilterHash() => r'214828582fccaed1b31a361571f6a39507d0c155';

/// What a customer, or a shop, looks for in their orders.

final class OrderListFilterFamily extends $Family
    with
        $ClassFamilyOverride<
          OrderListFilter,
          OrderFilter,
          OrderFilter,
          OrderFilter,
          OrderListSide
        > {
  OrderListFilterFamily._()
    : super(
        retry: null,
        name: r'orderListFilterProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// What a customer, or a shop, looks for in their orders.

  OrderListFilterProvider call(OrderListSide side) =>
      OrderListFilterProvider._(argument: side, from: this);

  @override
  String toString() => r'orderListFilterProvider';
}

/// What a customer, or a shop, looks for in their orders.

abstract class _$OrderListFilter extends $Notifier<OrderFilter> {
  late final _$args = ref.$arg as OrderListSide;
  OrderListSide get side => _$args;

  OrderFilter build(OrderListSide side);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<OrderFilter, OrderFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OrderFilter, OrderFilter>,
              OrderFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// The customer's orders, a page at a time. While a loaded order is still
/// active the pages up to it are re-fetched while they are on screen: every 12
/// seconds for a payment, 30 for a parcel. The list keeps its length.

@ProviderFor(CustomerOrders)
final customerOrdersProvider = CustomerOrdersProvider._();

/// The customer's orders, a page at a time. While a loaded order is still
/// active the pages up to it are re-fetched while they are on screen: every 12
/// seconds for a payment, 30 for a parcel. The list keeps its length.
final class CustomerOrdersProvider
    extends $AsyncNotifierProvider<CustomerOrders, PagedList<OrderModel>> {
  /// The customer's orders, a page at a time. While a loaded order is still
  /// active the pages up to it are re-fetched while they are on screen: every 12
  /// seconds for a payment, 30 for a parcel. The list keeps its length.
  CustomerOrdersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'customerOrdersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$customerOrdersHash();

  @$internal
  @override
  CustomerOrders create() => CustomerOrders();
}

String _$customerOrdersHash() => r'2bbf7fb81037b778456575d0ee100bbe04c53cd4';

/// The customer's orders, a page at a time. While a loaded order is still
/// active the pages up to it are re-fetched while they are on screen: every 12
/// seconds for a payment, 30 for a parcel. The list keeps its length.

abstract class _$CustomerOrders extends $AsyncNotifier<PagedList<OrderModel>> {
  FutureOr<PagedList<OrderModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<PagedList<OrderModel>>, PagedList<OrderModel>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<OrderModel>>,
                PagedList<OrderModel>
              >,
              AsyncValue<PagedList<OrderModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(CustomerOrder)
final customerOrderProvider = CustomerOrderFamily._();

final class CustomerOrderProvider
    extends $AsyncNotifierProvider<CustomerOrder, OrderModel> {
  CustomerOrderProvider._({
    required CustomerOrderFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'customerOrderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$customerOrderHash();

  @override
  String toString() {
    return r'customerOrderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  CustomerOrder create() => CustomerOrder();

  @override
  bool operator ==(Object other) {
    return other is CustomerOrderProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$customerOrderHash() => r'896183ae897b4587f0532e46cbfe9f005c3251ee';

final class CustomerOrderFamily extends $Family
    with
        $ClassFamilyOverride<
          CustomerOrder,
          AsyncValue<OrderModel>,
          OrderModel,
          FutureOr<OrderModel>,
          String
        > {
  CustomerOrderFamily._()
    : super(
        retry: null,
        name: r'customerOrderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CustomerOrderProvider call(String id) =>
      CustomerOrderProvider._(argument: id, from: this);

  @override
  String toString() => r'customerOrderProvider';
}

abstract class _$CustomerOrder extends $AsyncNotifier<OrderModel> {
  late final _$args = ref.$arg as String;
  String get id => _$args;

  FutureOr<OrderModel> build(String id);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<OrderModel>, OrderModel>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<OrderModel>, OrderModel>,
              AsyncValue<OrderModel>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(customerCheckoutStatus)
final customerCheckoutStatusProvider = CustomerCheckoutStatusFamily._();

final class CustomerCheckoutStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<CheckoutInventoryStatus>,
          CheckoutInventoryStatus,
          FutureOr<CheckoutInventoryStatus>
        >
    with
        $FutureModifier<CheckoutInventoryStatus>,
        $FutureProvider<CheckoutInventoryStatus> {
  CustomerCheckoutStatusProvider._({
    required CustomerCheckoutStatusFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'customerCheckoutStatusProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$customerCheckoutStatusHash();

  @override
  String toString() {
    return r'customerCheckoutStatusProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<CheckoutInventoryStatus> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<CheckoutInventoryStatus> create(Ref ref) {
    final argument = this.argument as String;
    return customerCheckoutStatus(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CustomerCheckoutStatusProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$customerCheckoutStatusHash() =>
    r'bbe1e81ced75c8819a346626a61abf8fd83b99ce';

final class CustomerCheckoutStatusFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<CheckoutInventoryStatus>, String> {
  CustomerCheckoutStatusFamily._()
    : super(
        retry: null,
        name: r'customerCheckoutStatusProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CustomerCheckoutStatusProvider call(String orderId) =>
      CustomerCheckoutStatusProvider._(argument: orderId, from: this);

  @override
  String toString() => r'customerCheckoutStatusProvider';
}

/// Sends one order to another address; its value says whether that runs.
/// Failures are rethrown for the screen to explain.

@ProviderFor(OrderAddressChange)
final orderAddressChangeProvider = OrderAddressChangeFamily._();

/// Sends one order to another address; its value says whether that runs.
/// Failures are rethrown for the screen to explain.
final class OrderAddressChangeProvider
    extends $NotifierProvider<OrderAddressChange, bool> {
  /// Sends one order to another address; its value says whether that runs.
  /// Failures are rethrown for the screen to explain.
  OrderAddressChangeProvider._({
    required OrderAddressChangeFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'orderAddressChangeProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$orderAddressChangeHash();

  @override
  String toString() {
    return r'orderAddressChangeProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  OrderAddressChange create() => OrderAddressChange();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is OrderAddressChangeProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$orderAddressChangeHash() =>
    r'9faf3005b52fd05067d9a1f7e74f21da850c4a65';

/// Sends one order to another address; its value says whether that runs.
/// Failures are rethrown for the screen to explain.

final class OrderAddressChangeFamily extends $Family
    with $ClassFamilyOverride<OrderAddressChange, bool, bool, bool, String> {
  OrderAddressChangeFamily._()
    : super(
        retry: null,
        name: r'orderAddressChangeProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Sends one order to another address; its value says whether that runs.
  /// Failures are rethrown for the screen to explain.

  OrderAddressChangeProvider call(String orderId) =>
      OrderAddressChangeProvider._(argument: orderId, from: this);

  @override
  String toString() => r'orderAddressChangeProvider';
}

/// Sends one order to another address; its value says whether that runs.
/// Failures are rethrown for the screen to explain.

abstract class _$OrderAddressChange extends $Notifier<bool> {
  late final _$args = ref.$arg as String;
  String get orderId => _$args;

  bool build(String orderId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Confirms that one order arrived; its value says whether that runs.
/// Failures are rethrown for the screen to explain.

@ProviderFor(OrderArrival)
final orderArrivalProvider = OrderArrivalFamily._();

/// Confirms that one order arrived; its value says whether that runs.
/// Failures are rethrown for the screen to explain.
final class OrderArrivalProvider extends $NotifierProvider<OrderArrival, bool> {
  /// Confirms that one order arrived; its value says whether that runs.
  /// Failures are rethrown for the screen to explain.
  OrderArrivalProvider._({
    required OrderArrivalFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'orderArrivalProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$orderArrivalHash();

  @override
  String toString() {
    return r'orderArrivalProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  OrderArrival create() => OrderArrival();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is OrderArrivalProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$orderArrivalHash() => r'6fea160e3feb92ae8a70d9b36c936b1c46f84efc';

/// Confirms that one order arrived; its value says whether that runs.
/// Failures are rethrown for the screen to explain.

final class OrderArrivalFamily extends $Family
    with $ClassFamilyOverride<OrderArrival, bool, bool, bool, String> {
  OrderArrivalFamily._()
    : super(
        retry: null,
        name: r'orderArrivalProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Confirms that one order arrived; its value says whether that runs.
  /// Failures are rethrown for the screen to explain.

  OrderArrivalProvider call(String orderId) =>
      OrderArrivalProvider._(argument: orderId, from: this);

  @override
  String toString() => r'orderArrivalProvider';
}

/// Confirms that one order arrived; its value says whether that runs.
/// Failures are rethrown for the screen to explain.

abstract class _$OrderArrival extends $Notifier<bool> {
  late final _$args = ref.$arg as String;
  String get orderId => _$args;

  bool build(String orderId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Pay-again and cancel for one unpaid order. Both act on every order of the
/// checkout that created it. The running action disables both buttons;
/// failures are rethrown for the screen to explain.

@ProviderFor(UnpaidOrderActions)
final unpaidOrderActionsProvider = UnpaidOrderActionsFamily._();

/// Pay-again and cancel for one unpaid order. Both act on every order of the
/// checkout that created it. The running action disables both buttons;
/// failures are rethrown for the screen to explain.
final class UnpaidOrderActionsProvider
    extends $NotifierProvider<UnpaidOrderActions, UnpaidOrderAction?> {
  /// Pay-again and cancel for one unpaid order. Both act on every order of the
  /// checkout that created it. The running action disables both buttons;
  /// failures are rethrown for the screen to explain.
  UnpaidOrderActionsProvider._({
    required UnpaidOrderActionsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'unpaidOrderActionsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$unpaidOrderActionsHash();

  @override
  String toString() {
    return r'unpaidOrderActionsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  UnpaidOrderActions create() => UnpaidOrderActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UnpaidOrderAction? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UnpaidOrderAction?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UnpaidOrderActionsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$unpaidOrderActionsHash() =>
    r'ef598fecaefd1eb954936fe76d1a26138956e11d';

/// Pay-again and cancel for one unpaid order. Both act on every order of the
/// checkout that created it. The running action disables both buttons;
/// failures are rethrown for the screen to explain.

final class UnpaidOrderActionsFamily extends $Family
    with
        $ClassFamilyOverride<
          UnpaidOrderActions,
          UnpaidOrderAction?,
          UnpaidOrderAction?,
          UnpaidOrderAction?,
          String
        > {
  UnpaidOrderActionsFamily._()
    : super(
        retry: null,
        name: r'unpaidOrderActionsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Pay-again and cancel for one unpaid order. Both act on every order of the
  /// checkout that created it. The running action disables both buttons;
  /// failures are rethrown for the screen to explain.

  UnpaidOrderActionsProvider call(String orderId) =>
      UnpaidOrderActionsProvider._(argument: orderId, from: this);

  @override
  String toString() => r'unpaidOrderActionsProvider';
}

/// Pay-again and cancel for one unpaid order. Both act on every order of the
/// checkout that created it. The running action disables both buttons;
/// failures are rethrown for the screen to explain.

abstract class _$UnpaidOrderActions extends $Notifier<UnpaidOrderAction?> {
  late final _$args = ref.$arg as String;
  String get orderId => _$args;

  UnpaidOrderAction? build(String orderId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<UnpaidOrderAction?, UnpaidOrderAction?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<UnpaidOrderAction?, UnpaidOrderAction?>,
              UnpaidOrderAction?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Downloads an order's PDF receipt and hands it to the share sheet, where
/// the customer saves or sends it. The state is loading while it runs and
/// holds the last error.

@ProviderFor(OrderReceiptDownloader)
final orderReceiptDownloaderProvider = OrderReceiptDownloaderFamily._();

/// Downloads an order's PDF receipt and hands it to the share sheet, where
/// the customer saves or sends it. The state is loading while it runs and
/// holds the last error.
final class OrderReceiptDownloaderProvider
    extends $AsyncNotifierProvider<OrderReceiptDownloader, void> {
  /// Downloads an order's PDF receipt and hands it to the share sheet, where
  /// the customer saves or sends it. The state is loading while it runs and
  /// holds the last error.
  OrderReceiptDownloaderProvider._({
    required OrderReceiptDownloaderFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'orderReceiptDownloaderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$orderReceiptDownloaderHash();

  @override
  String toString() {
    return r'orderReceiptDownloaderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  OrderReceiptDownloader create() => OrderReceiptDownloader();

  @override
  bool operator ==(Object other) {
    return other is OrderReceiptDownloaderProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$orderReceiptDownloaderHash() =>
    r'dd125355c42e861a3ba9973f5cfc8b816cc13b8b';

/// Downloads an order's PDF receipt and hands it to the share sheet, where
/// the customer saves or sends it. The state is loading while it runs and
/// holds the last error.

final class OrderReceiptDownloaderFamily extends $Family
    with
        $ClassFamilyOverride<
          OrderReceiptDownloader,
          AsyncValue<void>,
          void,
          FutureOr<void>,
          String
        > {
  OrderReceiptDownloaderFamily._()
    : super(
        retry: null,
        name: r'orderReceiptDownloaderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Downloads an order's PDF receipt and hands it to the share sheet, where
  /// the customer saves or sends it. The state is loading while it runs and
  /// holds the last error.

  OrderReceiptDownloaderProvider call(String orderId) =>
      OrderReceiptDownloaderProvider._(argument: orderId, from: this);

  @override
  String toString() => r'orderReceiptDownloaderProvider';
}

/// Downloads an order's PDF receipt and hands it to the share sheet, where
/// the customer saves or sends it. The state is loading while it runs and
/// holds the last error.

abstract class _$OrderReceiptDownloader extends $AsyncNotifier<void> {
  late final _$args = ref.$arg as String;
  String get orderId => _$args;

  FutureOr<void> build(String orderId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
