// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stock_alert_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(stockAlertRepository)
final stockAlertRepositoryProvider = StockAlertRepositoryProvider._();

final class StockAlertRepositoryProvider
    extends
        $FunctionalProvider<
          StockAlertRepository,
          StockAlertRepository,
          StockAlertRepository
        >
    with $Provider<StockAlertRepository> {
  StockAlertRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stockAlertRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stockAlertRepositoryHash();

  @$internal
  @override
  $ProviderElement<StockAlertRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  StockAlertRepository create(Ref ref) {
    return stockAlertRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StockAlertRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StockAlertRepository>(value),
    );
  }
}

String _$stockAlertRepositoryHash() =>
    r'3331928fe15bccdfd4b7828d097c26655ac0785a';

/// The seller's low-stock limits, by product id.

@ProviderFor(StockAlerts)
final stockAlertsProvider = StockAlertsProvider._();

/// The seller's low-stock limits, by product id.
final class StockAlertsProvider
    extends $AsyncNotifierProvider<StockAlerts, Map<String, int>> {
  /// The seller's low-stock limits, by product id.
  StockAlertsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stockAlertsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stockAlertsHash();

  @$internal
  @override
  StockAlerts create() => StockAlerts();
}

String _$stockAlertsHash() => r'b97bee61e4b5dfbc6f14a798cc6a85af3a1cb010';

/// The seller's low-stock limits, by product id.

abstract class _$StockAlerts extends $AsyncNotifier<Map<String, int>> {
  FutureOr<Map<String, int>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<Map<String, int>>, Map<String, int>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Map<String, int>>, Map<String, int>>,
              AsyncValue<Map<String, int>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
