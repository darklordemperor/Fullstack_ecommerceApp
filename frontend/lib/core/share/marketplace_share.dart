import 'dart:async';

import 'package:ecommerce_frontend/core/config/env_config.dart';
import 'package:ecommerce_frontend/core/telemetry/telemetry.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';

part 'marketplace_share.g.dart';

/// Creates canonical public marketplace URLs without coupling widgets to the
/// deployment domain.
class MarketplaceLinkBuilder {
  MarketplaceLinkBuilder(Uri baseUri) : _baseUri = _validate(baseUri);

  final Uri _baseUri;

  factory MarketplaceLinkBuilder.fromEnvironment() {
    final value = EnvConfig.configuredShareBaseUrl.trim();
    if (value.isEmpty) {
      throw StateError('APP_SHARE_BASE_URL is required before marketplace links can be shared.');
    }
    final uri = Uri.tryParse(value);
    if (uri == null) {
      throw StateError('APP_SHARE_BASE_URL must be a valid absolute URL.');
    }
    if (EnvConfig.current != .dev &&
        (uri.host.endsWith('.example.com') || uri.host == 'example.com')) {
      throw StateError('Replace the APP_SHARE_BASE_URL placeholder before release.');
    }
    if (EnvConfig.current != .dev && uri.scheme != 'https') {
      throw StateError('APP_SHARE_BASE_URL must use HTTPS outside development.');
    }
    return MarketplaceLinkBuilder(uri);
  }

  Uri product(String productId) => _marketplaceUri('products', productId);

  Uri seller(String sellerKey) => _marketplaceUri('sellers', sellerKey);

  Uri wishlist(String code) => _marketplaceUri('wishlists', code);

  Uri _marketplaceUri(String resource, String id) {
    final cleanId = id.trim();
    if (cleanId.isEmpty) throw ArgumentError.value(id, 'id', 'cannot be empty');
    return Uri(
      scheme: _baseUri.scheme,
      host: _baseUri.host,
      port: _baseUri.hasPort ? _baseUri.port : null,
      pathSegments: [resource, cleanId],
      queryParameters: const {'utm_source': 'app_share', 'utm_medium': 'share'},
    );
  }

  static Uri _validate(Uri uri) {
    if (!uri.hasScheme || !uri.hasAuthority || uri.host.isEmpty) {
      throw ArgumentError.value(uri, 'baseUri', 'must be an absolute URL');
    }
    if (uri.path.isNotEmpty && uri.path != '/') {
      throw ArgumentError.value(uri, 'baseUri', 'must be an origin without a path');
    }
    if (uri.hasQuery || uri.hasFragment) {
      throw ArgumentError.value(uri, 'baseUri', 'must not contain a query or fragment');
    }
    return uri;
  }
}

abstract interface class MarketplaceShareGateway {
  Future<ShareResult> share({required String title, required String text, required Rect origin});
}

class NativeMarketplaceShareGateway implements MarketplaceShareGateway {
  const NativeMarketplaceShareGateway();

  @override
  Future<ShareResult> share({required String title, required String text, required Rect origin}) {
    return SharePlus.instance.share(
      ShareParams(subject: title, text: text, sharePositionOrigin: origin),
    );
  }
}

Rect shareOriginForContext(BuildContext context) {
  final renderBox = context.findRenderObject();
  if (renderBox is! RenderBox || !renderBox.hasSize) {
    return const .fromLTWH(0, 0, 1, 1);
  }
  final origin = renderBox.localToGlobal(.zero);
  return origin & renderBox.size;
}

@riverpod
MarketplaceLinkBuilder marketplaceLinkBuilder(Ref ref) => .fromEnvironment();

@riverpod
MarketplaceShareGateway marketplaceShareGateway(Ref ref) => const NativeMarketplaceShareGateway();

@riverpod
class MarketplaceShareController extends _$MarketplaceShareController {
  @override
  AsyncValue<void> build() {
    return const AsyncData(null);
  }

  Future<void> shareProduct({
    required String productId,
    required String productName,
    required Rect origin,
  }) async {
    final link = ref.read(marketplaceLinkBuilderProvider).product(productId);
    await _share(
      eventName: 'share_product',
      eventParameters: {'product_id': productId},
      title: productName,
      text: 'Take a look at $productName\n$link',
      origin: origin,
    );
  }

  Future<void> shareSeller({
    required String sellerKey,
    required String shopName,
    required Rect origin,
  }) async {
    final link = ref.read(marketplaceLinkBuilderProvider).seller(sellerKey);
    await _share(
      eventName: 'share_seller',
      eventParameters: {'seller': sellerKey},
      title: shopName,
      text: 'Visit $shopName on ShopApp\n$link',
      origin: origin,
    );
  }

  /// [title] never names the customer, and the event leaves out the code: it
  /// is the key to the list.
  Future<void> shareWishlist({
    required String code,
    required String title,
    required Rect origin,
  }) async {
    final link = ref.read(marketplaceLinkBuilderProvider).wishlist(code);
    await _share(
      eventName: 'share_wishlist',
      eventParameters: const {},
      title: title,
      text: '$title\n$link',
      origin: origin,
    );
  }

  Future<void> _share({
    required String eventName,
    required Map<String, Object> eventParameters,
    required String title,
    required String text,
    required Rect origin,
  }) async {
    state = const AsyncLoading();
    try {
      final result = await ref
          .read(marketplaceShareGatewayProvider)
          .share(title: title, text: text, origin: origin);
      if (!ref.mounted) return;
      state = const AsyncData(null);
      if (result.status == .success) {
        unawaited(AnalyticsLog.event(eventName, parameters: eventParameters));
      }
    } catch (error, stackTrace) {
      if (!ref.mounted) return;
      state = AsyncError(error, stackTrace);
    }
  }
}
