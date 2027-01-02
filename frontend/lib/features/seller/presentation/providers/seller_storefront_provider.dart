import 'dart:async';

import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/data/repositories/seller_storefront_repository_impl.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/seller_storefront_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'seller_storefront_provider.g.dart';

@riverpod
SellerStorefrontRepository sellerStorefrontRepository(Ref ref) {
  return SellerStorefrontRepositoryImpl(ref.watch(dioProvider));
}

/// What the shop page shows, its filters and the last failed action included.
class SellerStorefrontData {
  const SellerStorefrontData({
    required this.profile,
    required this.products,
    this.bestsellers,
    this.newest,
    this.vouchers = const [],
    this.followStatus,
    this.followInProgress = false,
    this.notificationInProgress = false,
    this.productsLoading = false,
    this.searchQuery = '',
    this.category = '',
    this.sort = 'newest',
    this.minRating,
    this.actionError,
    this.actionErrorSerial = 0,
  });

  final SellerProfileModel profile;
  final ProductPageModel products;
  final ProductPageModel? bestsellers;
  final ProductPageModel? newest;
  final List<ShopVoucherModel> vouchers;
  final SellerFollowStatusModel? followStatus;
  final bool followInProgress;
  final bool notificationInProgress;
  final bool productsLoading;
  final String searchQuery;
  final String category;
  final String sort;

  /// Lowest average rating listed; null lists every product.
  final int? minRating;
  final Object? actionError;
  final int actionErrorSerial;

  SellerStorefrontData copyWith({
    SellerProfileModel? profile,
    SellerFollowStatusModel? followStatus,
    bool? followInProgress,
    bool? notificationInProgress,
    bool? productsLoading,
    ProductPageModel? products,
    ProductPageModel? bestsellers,
    ProductPageModel? newest,
    List<ShopVoucherModel>? vouchers,
    String? searchQuery,
    String? category,
    String? sort,
    int? Function()? minRating,
    Object? actionError,
    bool clearActionError = false,
    int? actionErrorSerial,
  }) {
    return SellerStorefrontData(
      profile: profile ?? this.profile,
      products: products ?? this.products,
      bestsellers: bestsellers ?? this.bestsellers,
      newest: newest ?? this.newest,
      vouchers: vouchers ?? this.vouchers,
      followStatus: followStatus ?? this.followStatus,
      followInProgress: followInProgress ?? this.followInProgress,
      notificationInProgress: notificationInProgress ?? this.notificationInProgress,
      productsLoading: productsLoading ?? this.productsLoading,
      searchQuery: searchQuery ?? this.searchQuery,
      category: category ?? this.category,
      sort: sort ?? this.sort,
      minRating: minRating == null ? this.minRating : minRating(),
      actionError: clearActionError ? null : actionError ?? this.actionError,
      actionErrorSerial: actionErrorSerial ?? this.actionErrorSerial,
    );
  }
}

class SellerSummaryData {
  const SellerSummaryData({
    required this.profile,
    this.followStatus,
    this.followInProgress = false,
    this.actionError,
    this.actionErrorSerial = 0,
  });

  final SellerProfileModel profile;
  final SellerFollowStatusModel? followStatus;
  final bool followInProgress;
  final Object? actionError;
  final int actionErrorSerial;

  SellerSummaryData copyWith({
    SellerProfileModel? profile,
    SellerFollowStatusModel? followStatus,
    bool? followInProgress,
    Object? actionError,
    bool clearActionError = false,
    int? actionErrorSerial,
  }) {
    return SellerSummaryData(
      profile: profile ?? this.profile,
      followStatus: followStatus ?? this.followStatus,
      followInProgress: followInProgress ?? this.followInProgress,
      actionError: clearActionError ? null : actionError ?? this.actionError,
      actionErrorSerial: actionErrorSerial ?? this.actionErrorSerial,
    );
  }
}

@riverpod
class ProductSellerSummary extends _$ProductSellerSummary {
  @override
  Future<SellerSummaryData> build(String sellerKey) async {
    ref.watch(sessionEpochProvider);
    final loggedIn = ref.watch(authProvider.select((state) => state.isLoggedIn));
    final repository = ref.read(sellerStorefrontRepositoryProvider);
    if (!loggedIn) {
      return SellerSummaryData(profile: await repository.profile(sellerKey));
    }
    final results = await Future.wait<Object>([
      repository.profile(sellerKey),
      repository.followStatus(sellerKey),
    ]);
    return SellerSummaryData(
      profile: results[0] as SellerProfileModel,
      followStatus: results[1] as SellerFollowStatusModel,
    );
  }

  Future<void> toggleFollow() async {
    if (!ref.read(authProvider).isLoggedIn) {
      throw StateError('Sign in before following a seller.');
    }
    final current = state.value;
    if (current == null || current.followInProgress) return;
    state = AsyncData(current.copyWith(followInProgress: true, clearActionError: true));
    try {
      final repository = ref.read(sellerStorefrontRepositoryProvider);
      final status = current.followStatus?.following == true
          ? await repository.unfollow(sellerKey)
          : await repository.follow(sellerKey);
      if (!ref.mounted) return;
      state = AsyncData(
        current.copyWith(
          profile: current.profile.withFollowers(status.followerCount),
          followStatus: status,
          followInProgress: false,
          clearActionError: true,
        ),
      );
      ref.invalidate(followingSellersProvider);
      ref.invalidate(sellerStorefrontProvider);
      unawaited(
        AnalyticsLog.event(
          status.following ? 'follow_seller' : 'unfollow_seller',
          parameters: {'seller_id': status.sellerId},
        ),
      );
    } catch (error) {
      if (!ref.mounted) return;
      state = AsyncData(
        current.copyWith(
          followInProgress: false,
          actionError: error,
          actionErrorSerial: current.actionErrorSerial + 1,
        ),
      );
    }
  }
}

@riverpod
class SellerStorefront extends _$SellerStorefront {
  Timer? _searchDebounce;
  int _productRequest = 0;

  @override
  Future<SellerStorefrontData> build(String sellerKey) async {
    ref.onDispose(() {
      _searchDebounce?.cancel();
    });
    ref.watch(sessionEpochProvider);
    final repository = ref.read(sellerStorefrontRepositoryProvider);
    final loggedIn = ref.watch(authProvider.select((state) => state.isLoggedIn));
    final results = await Future.wait<Object>([
      repository.profile(sellerKey),
      repository.products(sellerKey, limit: 8, sort: 'bestseller'),
      repository.products(sellerKey, limit: 8),
      repository.products(sellerKey),
      repository.vouchers(sellerKey),
    ]);
    final profile = results[0] as SellerProfileModel;
    final bestsellers = results[1] as ProductPageModel;
    final newest = results[2] as ProductPageModel;
    final products = results[3] as ProductPageModel;
    final vouchers = results[4] as List<ShopVoucherModel>;
    SellerFollowStatusModel? followStatus;
    if (loggedIn) {
      followStatus = await repository.followStatus(sellerKey);
    }
    return SellerStorefrontData(
      profile: profile,
      products: products,
      bestsellers: bestsellers,
      newest: newest,
      vouchers: vouchers,
      followStatus: followStatus,
    );
  }

  Future<void> toggleFollow() async {
    if (!ref.read(authProvider).isLoggedIn) {
      throw StateError('Sign in before following a seller.');
    }
    final current = state.value;
    if (current == null || current.followInProgress) return;
    final repository = ref.read(sellerStorefrontRepositoryProvider);
    state = AsyncData(current.copyWith(followInProgress: true));
    try {
      final status = current.followStatus?.following == true
          ? await repository.unfollow(sellerKey)
          : await repository.follow(sellerKey);
      if (!ref.mounted) return;
      state = AsyncData(
        current.copyWith(
          profile: current.profile.withFollowers(status.followerCount),
          followStatus: status,
          followInProgress: false,
        ),
      );
      ref.invalidate(followingSellersProvider);
      ref.invalidate(productSellerSummaryProvider);
      unawaited(
        AnalyticsLog.event(
          status.following ? 'follow_seller' : 'unfollow_seller',
          parameters: {'seller_id': status.sellerId},
        ),
      );
    } catch (error) {
      if (ref.mounted) {
        state = AsyncData(
          current.copyWith(
            followInProgress: false,
            actionError: error,
            actionErrorSerial: current.actionErrorSerial + 1,
          ),
        );
      }
    }
  }

  Future<void> toggleNotifications() async {
    final current = state.value;
    if (current == null ||
        current.followStatus?.following != true ||
        current.notificationInProgress) {
      return;
    }
    state = AsyncData(current.copyWith(notificationInProgress: true, clearActionError: true));
    try {
      final status = await ref
          .read(sellerStorefrontRepositoryProvider)
          .setNotifications(sellerKey, enabled: !current.followStatus!.notificationsEnabled);
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(followStatus: status, notificationInProgress: false));
    } catch (error) {
      if (!ref.mounted) return;
      state = AsyncData(
        current.copyWith(
          notificationInProgress: false,
          actionError: error,
          actionErrorSerial: current.actionErrorSerial + 1,
        ),
      );
    }
  }

  void setSearch(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      unawaited(_loadProducts(search: query.trim(), page: 1));
    });
  }

  void setCategory(String category) {
    unawaited(_loadProducts(category: category, page: 1));
  }

  void setSort(String sort) {
    unawaited(_loadProducts(sort: sort, page: 1));
  }

  void setMinRating(int? minRating) {
    unawaited(_loadProducts(minRating: () => minRating, page: 1));
  }

  void setPage(int page) {
    unawaited(_loadProducts(page: page));
  }

  Future<void> _loadProducts({
    String? search,
    String? category,
    String? sort,
    int? Function()? minRating,
    int? page,
  }) async {
    final current = state.value;
    if (current == null) return;
    final nextSearch = search ?? current.searchQuery;
    final nextCategory = category ?? current.category;
    final nextSort = sort ?? current.sort;
    final nextMinRating = minRating == null ? current.minRating : minRating();
    final nextPage = page ?? current.products.meta.page;
    final request = ++_productRequest;
    state = AsyncData(
      current.copyWith(
        searchQuery: nextSearch,
        category: nextCategory,
        sort: nextSort,
        minRating: () => nextMinRating,
        productsLoading: true,
        clearActionError: true,
      ),
    );
    try {
      final products = await ref
          .read(sellerStorefrontRepositoryProvider)
          .products(
            sellerKey,
            page: nextPage,
            search: nextSearch,
            category: nextCategory,
            sort: nextSort,
            minRating: nextMinRating,
          );
      if (!ref.mounted || request != _productRequest) return;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          products: products,
          searchQuery: nextSearch,
          category: nextCategory,
          sort: nextSort,
          minRating: () => nextMinRating,
          productsLoading: false,
        ),
      );
    } catch (error) {
      if (!ref.mounted || request != _productRequest) return;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          productsLoading: false,
          actionError: error,
          actionErrorSerial: latest.actionErrorSerial + 1,
        ),
      );
    }
  }
}

@riverpod
class FollowingSellers extends _$FollowingSellers {
  @override
  Future<FollowedSellerPageModel> build() {
    ref.watch(sessionEpochProvider);
    ref.watch(authProvider.select((state) => state.isLoggedIn));
    return ref.read(sellerStorefrontRepositoryProvider).followedSellers();
  }

  Future<void> setNotifications(String sellerKey, {required bool enabled}) async {
    final current = state.value;
    if (current == null) return;
    try {
      await ref
          .read(sellerStorefrontRepositoryProvider)
          .setNotifications(sellerKey, enabled: enabled);
      if (!ref.mounted) return;
      ref.invalidate(sellerStorefrontProvider);
      ref.invalidate(productSellerSummaryProvider);
      state = AsyncData(
        FollowedSellerPageModel(
          items: [
            for (final item in current.items)
              if (item.profile.sellerId == sellerKey || item.profile.slug == sellerKey)
                FollowedSellerModel(profile: item.profile, notificationsEnabled: enabled)
              else
                item,
          ],
        ),
      );
    } catch (error, stackTrace) {
      if (!ref.mounted) return;
      state = AsyncError(error, stackTrace);
    }
  }
}
