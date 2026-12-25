import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/features/product/data/repositories/product_category_repository_impl.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_category.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/product_category_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'product_category_provider.g.dart';

@Riverpod(keepAlive: true)
ProductCategoryRepository productCategoryRepository(Ref ref) =>
    ProductCategoryRepositoryImpl(ref.watch(dioProvider));

Duration? _noRetry(int count, Object error) => null;

/// The categories as the API lists them. Pulling the catalog to refresh loads
/// them again.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<List<ProductCategory>> loadedCategories(Ref ref) {
  ref.watch(reconnectEpochProvider);
  return ref.watch(productCategoryRepositoryProvider).list();
}

/// The shop's categories. No page waits for them: the initial ones show until
/// they are loaded, and the last loaded ones when loading fails.
@Riverpod(keepAlive: true)
List<ProductCategory> productCategories(Ref ref) =>
    ref.watch(loadedCategoriesProvider).value ?? ProductCategory.initial;

extension ProductCategoryLabels on WidgetRef {
  /// The category's name in the app's language; the code itself for one the
  /// list does not know.
  String categoryLabel(BuildContext context, String code) {
    final language = Localizations.localeOf(context).languageCode;
    return watch(
      productCategoriesProvider.select(
        (categories) =>
            categories.where((category) => category.code == code).firstOrNull?.name(language) ??
            code,
      ),
    );
  }
}
