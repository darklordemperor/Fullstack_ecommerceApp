import 'dart:convert';

import 'package:ecommerce_frontend/core/files/text_file_picker.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/product_import_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/product_import.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/product_import_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'product_import_provider.g.dart';

@riverpod
ProductImportRepository productImportRepository(Ref ref) =>
    ProductImportRepositoryImpl(ref.watch(dioProvider));

/// The file being added: nothing yet, what the check found, or what was
/// added. Loading and errors are those of the last step.
@riverpod
class ProductImport extends _$ProductImport {
  String _csv = '';

  @override
  Future<ProductImportResult?> build() async {
    ref.watch(sessionEpochProvider);
    return null;
  }

  /// Hands [template] to the share sheet. The byte order mark makes Excel
  /// read Thai text correctly.
  Future<void> shareTemplate(String template, Rect origin) => ref
      .read(fileShareGatewayProvider)
      .shareFile(
        fileName: 'products.csv',
        mimeType: 'text/csv',
        bytes: utf8.encode('\u{feff}$template'),
        origin: origin,
      );

  /// Lets the seller choose a file and checks it; nothing is stored.
  Future<void> chooseFile() async {
    if (state.isLoading) return;
    final epoch = ref.read(sessionEpochProvider);
    final link = ref.keepAlive();
    try {
      final csv = await ref.read(textFilePickerProvider).pickCsv();
      if (csv == null || !ref.mounted) return;
      if (ref.read(sessionEpochProvider) != epoch) return;
      _csv = csv;
      await _send(checkOnly: true);
    } catch (error, stack) {
      if (!ref.mounted) return;
      state = AsyncError(error, stack);
    } finally {
      link.close();
    }
  }

  /// Adds the products of the checked file.
  Future<void> addProducts() async {
    if (state.isLoading || !(state.value?.checkedOnly ?? false)) return;
    final link = ref.keepAlive();
    await _send(checkOnly: false);
    link.close();
    if (!ref.mounted) return;
    ref
      ..invalidate(sellerStatsProvider)
      ..invalidate(sellerProductsProvider)
      ..invalidate(productsProvider);
  }

  Future<void> _send({required bool checkOnly}) async {
    final epoch = ref.read(sessionEpochProvider);
    state = const AsyncLoading();
    final result = await AsyncValue.guard<ProductImportResult?>(
      () => ref.read(productImportRepositoryProvider).send(_csv, checkOnly: checkOnly),
    );
    if (!ref.mounted) return;
    if (ref.read(sessionEpochProvider) != epoch) return;
    state = result;
  }
}
