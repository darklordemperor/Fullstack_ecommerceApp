import 'package:ecommerce_frontend/core/files/text_file_picker.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/product_update_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/product_update.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/product_update_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'product_update_provider.g.dart';

@riverpod
ProductUpdateRepository productUpdateRepository(Ref ref) =>
    ProductUpdateRepositoryImpl(ref.watch(dioProvider));

/// The edited file: nothing yet, what the check found, or what was saved.
/// Loading and errors are those of the last step.
@riverpod
class ProductUpdate extends _$ProductUpdate {
  String _csv = '';

  @override
  Future<ProductUpdateResult?> build() async {
    ref.watch(sessionEpochProvider);
    return null;
  }

  /// Downloads the shop's products and hands the file to the share sheet.
  Future<void> download(Rect origin) => _step(() async {
    final bytes = await ref.read(productUpdateRepositoryProvider).download();
    if (!ref.mounted) return null;
    await ref
        .read(fileShareGatewayProvider)
        .shareFile(fileName: 'products.csv', mimeType: 'text/csv', bytes: bytes, origin: origin);
    return null;
  });

  /// Lets the seller choose the edited file and checks it; nothing is stored.
  Future<void> chooseFile() => _step(() async {
    final repository = ref.read(productUpdateRepositoryProvider);
    final csv = await ref.read(textFilePickerProvider).pickCsv();
    if (csv == null) return null;
    _csv = csv;
    return repository.send(csv, checkOnly: true);
  });

  /// Saves the changes of the checked file.
  Future<void> save() async {
    if (!(state.value?.checkedOnly ?? false)) return;
    final repository = ref.read(productUpdateRepositoryProvider);
    await _step(() => repository.send(_csv, checkOnly: false));
    if (!ref.mounted) return;
    ref
      ..invalidate(sellerStatsProvider)
      ..invalidate(sellerProductsProvider)
      ..invalidate(productsProvider);
  }

  Future<void> _step(Future<ProductUpdateResult?> Function() step) async {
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
