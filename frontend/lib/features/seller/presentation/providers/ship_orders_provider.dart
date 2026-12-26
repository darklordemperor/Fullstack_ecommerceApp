import 'package:ecommerce_frontend/core/files/text_file_picker.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/ship_orders_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/order_shipping.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/ship_orders_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ship_orders_provider.g.dart';

@riverpod
ShipOrdersRepository shipOrdersRepository(Ref ref) =>
    ShipOrdersRepositoryImpl(ref.watch(dioProvider));

/// The orders of the shop that wait for a parcel.
@riverpod
Future<List<OrderToShip>> ordersToShip(Ref ref) {
  ref.watch(sessionEpochProvider);
  return ref.watch(shipOrdersRepositoryProvider).waiting();
}

/// Ships many orders: nothing yet, what the check found, or what was shipped.
/// Loading and errors are those of the last step.
@riverpod
class ShipOrders extends _$ShipOrders {
  /// Sends the checked parcels, or their file, once more.
  Future<ShipOrdersResult> Function({required bool checkOnly})? _checked;

  @override
  Future<ShipOrdersResult?> build() async {
    ref.watch(sessionEpochProvider);
    return null;
  }

  /// Downloads the waiting orders and hands the file to the share sheet.
  Future<void> download(Rect origin) => _step(() async {
    final bytes = await ref.read(shipOrdersRepositoryProvider).download();
    if (!ref.mounted) return null;
    await ref
        .read(fileShareGatewayProvider)
        .shareFile(
          fileName: 'orders-to-ship.csv',
          mimeType: 'text/csv',
          bytes: bytes,
          origin: origin,
        );
    return null;
  });

  /// Lets the seller choose the filled-in file and checks it.
  Future<void> chooseFile() => _step(() async {
    final repository = ref.read(shipOrdersRepositoryProvider);
    final csv = await ref.read(textFilePickerProvider).pickCsv();
    if (csv == null) return null;
    _checked = ({required checkOnly}) => repository.sendFile(csv, checkOnly: checkOnly);
    return repository.sendFile(csv, checkOnly: true);
  });

  /// Checks the parcels typed in the app.
  Future<void> check(List<ShipParcel> parcels) => _step(() {
    final repository = ref.read(shipOrdersRepositoryProvider);
    _checked = ({required checkOnly}) => repository.sendParcels(parcels, checkOnly: checkOnly);
    return repository.sendParcels(parcels, checkOnly: true);
  });

  /// Ships the checked orders.
  Future<void> ship() async {
    final checked = _checked;
    if (checked == null || !(state.value?.checkedOnly ?? false)) return;
    await _step(() => checked(checkOnly: false));
    if (!ref.mounted) return;
    ref
      ..invalidate(ordersToShipProvider)
      ..invalidate(sellerStatsProvider)
      ..invalidate(sellerOrdersProvider);
  }

  /// Back to the list, to correct a number.
  void edit() => state = const AsyncData(null);

  Future<void> _step(Future<ShipOrdersResult?> Function() step) async {
    if (state.isLoading) return;
    final epoch = ref.read(sessionEpochProvider);
    final link = ref.keepAlive();
    state = const AsyncLoading();
    final result = await AsyncValue.guard(step);
    link.close();
    if (!ref.mounted) return;
    if (ref.read(sessionEpochProvider) != epoch) return;
    state = result;
  }
}
