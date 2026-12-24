import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/order_file_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/order_file_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'order_file_provider.g.dart';

@riverpod
OrderFileRepository orderFileRepository(Ref ref) => OrderFileRepositoryImpl(ref.watch(dioProvider));

/// Downloads the shop's orders as CSV and hands the file to the share sheet.
/// The state is loading while it runs and holds the last error.
@riverpod
class OrdersDownloader extends _$OrdersDownloader {
  @override
  Future<void> build() async {}

  Future<void> download(DateTime from, DateTime to, Rect origin) async {
    final repository = ref.read(orderFileRepositoryProvider);
    final share = ref.read(fileShareGatewayProvider);
    state = const AsyncLoading();
    // The share sheet can outlive the screen; finish the download anyway.
    final link = ref.keepAlive();
    try {
      final result = await AsyncValue.guard(() async {
        final day = DateFormat('yyyy-MM-dd', 'en');
        final (first, last) = (day.format(from), day.format(to));
        final bytes = await repository.orders(from: first, to: last);
        await share.shareFile(
          fileName: 'orders-$first-to-$last.csv',
          mimeType: 'text/csv',
          bytes: bytes,
          origin: origin,
        );
      });
      if (ref.mounted) state = result;
    } finally {
      link.close();
    }
  }
}

/// Downloads the packing slip of one order and hands it to the share sheet,
/// where the seller prints or saves it.
@riverpod
class PackingSlipDownloader extends _$PackingSlipDownloader {
  @override
  Future<void> build(String orderId) async {}

  Future<void> download(Rect origin, {required String language}) async {
    final repository = ref.read(orderFileRepositoryProvider);
    final share = ref.read(fileShareGatewayProvider);
    state = const AsyncLoading();
    final link = ref.keepAlive();
    try {
      final result = await AsyncValue.guard(() async {
        final bytes = await repository.packingSlip(orderId, language: language);
        await share.shareFile(
          fileName: 'packing-slip-$orderId.pdf',
          mimeType: 'application/pdf',
          bytes: bytes,
          origin: origin,
        );
      });
      if (ref.mounted) state = result;
    } finally {
      link.close();
    }
  }
}
