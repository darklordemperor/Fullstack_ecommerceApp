// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_file_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(orderFileRepository)
final orderFileRepositoryProvider = OrderFileRepositoryProvider._();

final class OrderFileRepositoryProvider
    extends
        $FunctionalProvider<
          OrderFileRepository,
          OrderFileRepository,
          OrderFileRepository
        >
    with $Provider<OrderFileRepository> {
  OrderFileRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'orderFileRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$orderFileRepositoryHash();

  @$internal
  @override
  $ProviderElement<OrderFileRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OrderFileRepository create(Ref ref) {
    return orderFileRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OrderFileRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OrderFileRepository>(value),
    );
  }
}

String _$orderFileRepositoryHash() =>
    r'8bff0f0388df35eb6cfb53d4e9a0bed329be023b';

/// Downloads the shop's orders as CSV and hands the file to the share sheet.
/// The state is loading while it runs and holds the last error.

@ProviderFor(OrdersDownloader)
final ordersDownloaderProvider = OrdersDownloaderProvider._();

/// Downloads the shop's orders as CSV and hands the file to the share sheet.
/// The state is loading while it runs and holds the last error.
final class OrdersDownloaderProvider
    extends $AsyncNotifierProvider<OrdersDownloader, void> {
  /// Downloads the shop's orders as CSV and hands the file to the share sheet.
  /// The state is loading while it runs and holds the last error.
  OrdersDownloaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ordersDownloaderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ordersDownloaderHash();

  @$internal
  @override
  OrdersDownloader create() => OrdersDownloader();
}

String _$ordersDownloaderHash() => r'4a9a6688f1d616def0f40c83d6a223b81ca8aafd';

/// Downloads the shop's orders as CSV and hands the file to the share sheet.
/// The state is loading while it runs and holds the last error.

abstract class _$OrdersDownloader extends $AsyncNotifier<void> {
  FutureOr<void> build();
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
    return element.handleCreate(ref, build);
  }
}

/// Downloads the packing slip of one order and hands it to the share sheet,
/// where the seller prints or saves it.

@ProviderFor(PackingSlipDownloader)
final packingSlipDownloaderProvider = PackingSlipDownloaderFamily._();

/// Downloads the packing slip of one order and hands it to the share sheet,
/// where the seller prints or saves it.
final class PackingSlipDownloaderProvider
    extends $AsyncNotifierProvider<PackingSlipDownloader, void> {
  /// Downloads the packing slip of one order and hands it to the share sheet,
  /// where the seller prints or saves it.
  PackingSlipDownloaderProvider._({
    required PackingSlipDownloaderFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'packingSlipDownloaderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$packingSlipDownloaderHash();

  @override
  String toString() {
    return r'packingSlipDownloaderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  PackingSlipDownloader create() => PackingSlipDownloader();

  @override
  bool operator ==(Object other) {
    return other is PackingSlipDownloaderProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$packingSlipDownloaderHash() =>
    r'236db923ae5a78d6664921e32e073eececc72288';

/// Downloads the packing slip of one order and hands it to the share sheet,
/// where the seller prints or saves it.

final class PackingSlipDownloaderFamily extends $Family
    with
        $ClassFamilyOverride<
          PackingSlipDownloader,
          AsyncValue<void>,
          void,
          FutureOr<void>,
          String
        > {
  PackingSlipDownloaderFamily._()
    : super(
        retry: null,
        name: r'packingSlipDownloaderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Downloads the packing slip of one order and hands it to the share sheet,
  /// where the seller prints or saves it.

  PackingSlipDownloaderProvider call(String orderId) =>
      PackingSlipDownloaderProvider._(argument: orderId, from: this);

  @override
  String toString() => r'packingSlipDownloaderProvider';
}

/// Downloads the packing slip of one order and hands it to the share sheet,
/// where the seller prints or saves it.

abstract class _$PackingSlipDownloader extends $AsyncNotifier<void> {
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
