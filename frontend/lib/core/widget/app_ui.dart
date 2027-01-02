import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/media/media_url.dart';
import 'package:ecommerce_frontend/core/network/active_api_base_url.dart';
import 'package:ecommerce_frontend/core/network/api_error_reference.dart';
import 'package:ecommerce_frontend/core/network/http_status_codes.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onNothingToPop});

  /// Opens a typed route when there is nothing to pop (a page opened from a
  /// deep link). Home when null.
  final VoidCallback? onNothingToPop;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.navigateBack,
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () {
        if (!context.mounted || popAnyNavigator(context)) return;
        final fallback = onNothingToPop;
        fallback == null ? const HomeRoute().go(context) : fallback();
      },
    );
  }
}

/// Pops the local navigator, then the root navigator, and only when neither
/// has a page to pop opens [fallback] (for pages opened from a deep link).
void goBack(BuildContext context, {GoRouteData fallback = const HomeRoute()}) {
  if (!context.mounted || popAnyNavigator(context)) return;
  fallback.go(context);
}

/// Pops the local navigator, or else the root one. False when neither has a
/// page to pop.
bool popAnyNavigator(BuildContext context) {
  final local = Navigator.maybeOf(context);
  if (local != null && local.canPop()) {
    local.pop();
    return true;
  }
  final root = Navigator.maybeOf(context, rootNavigator: true);
  if (root != null && root.canPop()) {
    root.pop();
    return true;
  }
  return false;
}

/// A rounded surface filled with the brand gradient, or the accent gradient
/// when [accent]. Content on it uses `context.visuals.onBrand`. [raised]
/// lifts it with the stronger shadow used for highlighted controls.
class AppBrandSurface extends StatelessWidget {
  const AppBrandSurface({
    super.key,
    required this.child,
    this.accent = false,
    this.raised = false,
    this.borderRadius = AppRadius.brXl,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final bool accent;
  final bool raised;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final visuals = context.visuals;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: accent ? visuals.accentGradient : visuals.brandGradient,
        borderRadius: borderRadius,
        boxShadow: raised ? visuals.raisedShadow : visuals.cardShadow,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// A softly tinted gradient panel for page intros; ordinary body text sits
/// on it.
class AppHeroPanel extends StatelessWidget {
  const AppHeroPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    this.margin = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Space outside the panel.
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final visuals = context.visuals;
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: visuals.heroGradient,
          borderRadius: AppRadius.brXl,
          boxShadow: visuals.cardShadow,
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Text painted with the brand gradient (or the accent gradient when
/// [accent]) instead of one flat tone. Semantics and finders still see the
/// plain [text].
class AppGradientText extends StatelessWidget {
  const AppGradientText(this.text, {super.key, this.style, this.accent = false, this.maxLines});

  final String text;
  final TextStyle? style;
  final bool accent;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final visuals = context.visuals;
    final gradient = accent ? visuals.accentGradient : visuals.brandGradient;
    // A gradient in the text style would start at the page's corner, not at the
    // text, so the mask it is.
    // ignore: flutter_skill_lints/flutter_save_layer_filter
    return ShaderMask(
      blendMode: .srcIn,
      shaderCallback: (bounds) => gradient.createShader(Offset.zero & bounds.size),
      child: Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: maxLines == null ? null : .ellipsis,
      ),
    );
  }
}

/// A small label on the brand (or, when [accent], the accent) gradient, for
/// statuses and categories.
class AppGradientPill extends StatelessWidget {
  const AppGradientPill({super.key, required this.label, this.accent = false});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return AppBrandSurface(
      accent: accent,
      raised: true,
      borderRadius: AppRadius.brPill,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.xs),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: context.visuals.onBrand, fontWeight: .w800),
      ),
    );
  }
}

/// A headline number with its label on a gradient tile, for dashboards.
class AppStatTile extends StatelessWidget {
  const AppStatTile({
    super.key,
    required this.label,
    required this.value,
    this.accent = false,
    this.centered = false,
  });

  final String label;
  final String value;
  final bool accent;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onBrand = context.visuals.onBrand;
    return AppBrandSurface(
      accent: accent,
      borderRadius: AppRadius.brLg,
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        crossAxisAlignment: centered ? .center : .start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: .ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(color: onBrand, fontWeight: .w900),
          ),
          AppSpace.gapXs,
          Text(
            label,
            textAlign: centered ? .center : .start,
            style: theme.textTheme.bodySmall?.copyWith(color: onBrand),
          ),
        ],
      ),
    );
  }
}

/// The raised bar at the bottom of cart and checkout: a surface with rounded
/// top corners and an upward shadow instead of a flat divider.
class AppActionBar extends StatelessWidget {
  const AppActionBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final shadow = context.visuals.cardShadow;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: .circular(AppRadius.xl)),
        boxShadow: [
          for (final layer in shadow)
            BoxShadow(
              color: layer.color,
              blurRadius: layer.blurRadius,
              offset: Offset(layer.offset.dx, -layer.offset.dy),
            ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: .min,
          children: [
            AppBrandSurface(
              raised: true,
              borderRadius: AppRadius.brPill,
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Icon(icon, size: AppIconSize.xxl * .72, color: context.visuals.onBrand),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: .center,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: .w700),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: .center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class AppErrorState extends StatelessWidget {
  const AppErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: Icons.cloud_off_outlined,
      title: context.l10n.loadFailedTitle,
      message: message,
      action: onRetry == null
          ? null
          : OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(context.l10n.tryAgain),
            ),
    );
  }
}

/// The end of a paged list: a "Load more" button while the server has more,
/// a spinner while the next page loads, and a retry after a failed page.
/// Nothing once every page is shown.
class AppLoadMoreFooter extends StatelessWidget {
  const AppLoadMoreFooter({
    super.key,
    required this.hasMore,
    required this.loading,
    required this.failed,
    required this.onLoadMore,
  });

  final bool hasMore;
  final bool loading;
  final bool failed;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (!hasMore) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
      child: Center(
        child: loading
            ? const SizedBox.square(
                dimension: 28,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : Column(
                mainAxisSize: .min,
                children: [
                  if (failed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.sm),
                      child: Text(
                        context.l10n.loadMoreFailed,
                        textAlign: .center,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ),
                  OutlinedButton.icon(
                    key: AppWidgetKeys.loadMoreButton,
                    onPressed: onLoadMore,
                    icon: Icon(failed ? Icons.refresh_rounded : Icons.expand_more_rounded),
                    label: Text(failed ? context.l10n.tryAgain : context.l10n.loadMore),
                  ),
                ],
              ),
      ),
    );
  }
}

class AppSegmentedTabBar extends StatelessWidget implements PreferredSizeWidget {
  const AppSegmentedTabBar({
    super.key,
    required this.tabs,
    this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 12),
  });

  final List<Widget> tabs;
  final EdgeInsetsGeometry padding;

  // A 48 px tab bar in 4 px of its own padding and 16 px around it. Asking
  // for less makes the app bar squeeze the buttons above it.
  @override
  Size get preferredSize => const .fromHeight(72);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final visuals = context.visuals;
    return Padding(
      padding: padding,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: AppRadius.brLg,
          border: Border.fromBorderSide(BorderSide(color: colors.outlineVariant)),
        ),
        child: TabBar(
          isScrollable: true,
          tabAlignment: .start,
          dividerColor: Colors.transparent,
          indicatorSize: .tab,
          labelColor: visuals.onBrand,
          unselectedLabelColor: colors.onSurfaceVariant,
          labelStyle: const TextStyle(fontWeight: .w800),
          unselectedLabelStyle: const TextStyle(fontWeight: .w700),
          indicator: BoxDecoration(
            gradient: visuals.brandGradient,
            borderRadius: AppRadius.brSm,
            boxShadow: visuals.raisedShadow,
          ),
          padding: const EdgeInsets.all(AppSpace.xs),
          tabs: tabs,
        ),
      ),
    );
  }
}

class AppInfoPanel extends StatelessWidget {
  const AppInfoPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Space outside the panel.
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      margin: margin,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.brXl,
        border: Border.fromBorderSide(BorderSide(color: colors.outlineVariant)),
        boxShadow: const [
          BoxShadow(color: Color(0x0F111827), blurRadius: 18, offset: Offset(0, 10)),
        ],
      ),
      child: child,
    );
  }
}

/// The message to show for [error], in [l10n]'s language, with the API's
/// error reference when there is one.
String friendlyError(Object error, AppLocalizations l10n) =>
    withApiErrorReference(_friendlyError(error, l10n), error);

String _friendlyError(Object error, AppLocalizations l10n) {
  debugPrint('App error: $error');
  if (error case DioException(response: final response?)) {
    final data = response.data;
    if (response.statusCode == HttpStatusCodes.badRequest &&
        data is Map &&
        data['error'] == 'quantity is greater than available stock') {
      return l10n.insufficientStock;
    }
    if (data is Map && data['code'] == 'email_not_verified') {
      return l10n.sellerApplyNeedsVerifiedEmail;
    }
    if (data is Map && data['code'] == 'delivery_address_required') {
      return l10n.checkoutAddressRequired;
    }
    if (data is Map && data['code'] == 'image_too_large') {
      return l10n.imageTooLarge;
    }
    if (data is Map && data['code'] == 'import_unreadable') {
      return l10n.productImportUnreadable;
    }
    if (data is Map && data['code'] == 'import_empty') {
      return l10n.productImportEmpty;
    }
    if (data is Map && data['code'] == 'import_columns') {
      return l10n.productImportColumns;
    }
    if (data is Map && data['code'] == 'import_too_many_rows') {
      return l10n.productImportTooManyRows;
    }
    if (data is Map && data['code'] == 'order_not_pending') {
      return l10n.orderNotPending;
    }
    if (data is Map && data['code'] == 'order_cancel_closed') {
      return l10n.orderCancelClosed;
    }
    if (data is Map && data['code'] == 'order_not_shipped') {
      return l10n.orderNotShipped;
    }
    if (data is Map && data['code'] == 'address_change_closed') {
      return l10n.orderAddressChangeClosed;
    }
    if (data is Map && data['code'] == 'payment_in_progress') {
      return l10n.paymentInProgress;
    }
    if (data is Map && data['code'] == 'saved_items_full') {
      return l10n.savedItemsFull;
    }
    if (data is Map && data['code'] == 'voucher_wallet_full') {
      return l10n.voucherWalletFull;
    }
    if (data is Map && data['code'] == 'product_in_stock') {
      return l10n.restockAlertInStock;
    }
    if (data is Map && data['code'] == 'invalid_question') {
      return l10n.questionInvalidLength;
    }
    if (data is Map && data['code'] == 'own_product_question') {
      return l10n.ownProductQuestion;
    }
    if (data is Map && data['code'] == 'too_many_open_questions') {
      return l10n.tooManyOpenQuestions;
    }
    if (data is Map && data['code'] == 'invalid_payout_account') {
      return l10n.invalidPayoutAccount;
    }
    if (data is Map && data['code'] == 'invalid_review_photo') {
      return l10n.invalidReviewPhoto;
    }
    if (data is Map && data['code'] == 'shop_on_holiday') {
      return l10n.shopOnHolidayError;
    }
    if (data is Map && data['code'] == 'points_unavailable') {
      return l10n.pointsUnavailable;
    }
    if (data is Map && data['code'] == 'bundle_limit') {
      return l10n.bundleLimit;
    }
    if (data is Map && data['code'] == 'invalid_bundle') {
      return l10n.bundleInvalid;
    }
    if (data is Map && data['code'] == 'flash_sale_limit') {
      return l10n.flashSaleLimit;
    }
    if (data is Map && data['code'] == 'flash_sale_overlap') {
      return l10n.flashSaleOverlap;
    }
    if (data is Map && data['code'] == 'invalid_flash_sale') {
      return l10n.invalidFlashSale;
    }
    if (data is Map && data['code'] == 'flash_sale_closed') {
      return l10n.flashSaleClosed;
    }
    if (data case {'code': 'invalid_sales_range' || 'order_export_too_large'}) {
      return l10n.downloadOrdersFewerDays;
    }
    if (data case {'code': 'invalid_order_note'}) return l10n.invalidOrderNoteError;
    if (data case {'code': 'packing_slip_unavailable'}) return l10n.packingSlipUnavailable;
    if (data case {'code': 'invalid_shop_news'}) return l10n.shopNewsInvalid;
    if (data case {'code': 'shop_news_limit'}) return l10n.shopNewsLimitError;
    if (data case {'code': 'staff_exists'}) return l10n.staffExistsError;
    if (data case {'code': 'staff_limit'}) return l10n.staffLimitError;
    if (data case {'code': 'invalid_staff'}) return l10n.invalidStaffError;
    if (data case {'code': 'staff_not_allowed'}) return l10n.staffNotAllowedError;
    if (data case {'code': 'staff_permission_required'}) return l10n.staffPermissionError;
    if (data is Map && data['code'] == 'receipt_unavailable') {
      return l10n.receiptUnavailable;
    }
    if (response.statusCode == HttpStatusCodes.conflict &&
        data is Map &&
        data['error'] == 'checkout inventory reservation has expired') {
      return l10n.reservationExpiredCancelled;
    }
  }
  final text = error.toString().toLowerCase();
  if (text.contains('401') || text.contains('unauthorized')) {
    return l10n.errorSignInAgain;
  }
  if (text.contains('socket') || text.contains('connection') || text.contains('dioexception')) {
    return l10n.errorConnection;
  }
  return l10n.errorGeneric;
}

/// A button's [label], or a small spinner while its action runs.
class AppBusyLabel extends StatelessWidget {
  const AppBusyLabel(this.label, {super.key, required this.busy});

  final String label;
  final bool busy;

  @override
  Widget build(BuildContext context) => busy
      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
      : Text(label);
}

/// How much of an uploaded picture a slot without a fixed size needs.
enum AppImageDetail {
  /// The 400 px copy: product cards and logos.
  thumbnail,

  /// The picture, decoded no wider than the screen: galleries and banners.
  screen,

  /// Every pixel, for a picture that can be zoomed.
  full,
}

class AppProductImage extends ConsumerWidget {
  const AppProductImage({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.detail = .screen,
    this.semanticLabel,
  });

  final String image;
  final double? width;
  final double? height;

  /// Used when neither [width] nor [height] is given.
  final AppImageDetail detail;

  /// Accessibility label announced for this image (e.g. the product name).
  /// When null/empty the image is treated as decorative.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolvedImage = AppResolvedImage(
      image: image,
      apiBaseUrl: ref.watch(activeApiBaseUrlProvider),
      width: width,
      height: height,
      detail: detail,
    );
    final child = width == null && height == null
        ? resolvedImage
        : SizedBox(width: width, height: height, child: resolvedImage);
    if (semanticLabel == null || semanticLabel!.isEmpty) return child;
    return Semantics(label: semanticLabel, image: true, child: child);
  }
}

/// The picture itself: inline data, an uploaded file or a web address, else a
/// placeholder.
class AppResolvedImage extends StatelessWidget {
  const AppResolvedImage({
    super.key,
    required this.image,
    required this.apiBaseUrl,
    this.width,
    this.height,
    this.detail = .screen,
  });

  final String image;
  final String apiBaseUrl;
  final double? width;
  final double? height;
  final AppImageDetail detail;

  @override
  Widget build(BuildContext context) {
    final sized = width != null || height != null;
    // The screen's width rather than the slot's: a slot grows on every frame
    // of a Hero flight, and each new width would decode the picture again.
    final cacheWidth = switch (width) {
      final width? => (width * 2).round(),
      null when !sized && detail == .screen =>
        (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).round(),
      null => null,
    };
    if (image.startsWith('data:image')) {
      final commaIndex = image.indexOf(',');
      if (commaIndex != -1) {
        try {
          final bytes = base64Decode(image.substring(commaIndex + 1));
          return Image.memory(
            bytes,
            width: width,
            height: height,
            fit: .cover,
            gaplessPlayback: true,
            // Decorative like the network branch: the name beside it is the label.
            excludeFromSemantics: true,
            cacheWidth: cacheWidth,
            errorBuilder: (_, _, _) => const AppImageFallback(),
          );
        } catch (error) {
          debugPrint('Image decode failed: $error');
        }
      }
    }

    // Small slots (lists, cart lines, avatars) load the 400 px thumbnail of
    // uploaded images; API-relative /media/ paths resolve to the API origin.
    final small = sized
        ? (width != null && width! <= 200) || (height != null && height! <= 200)
        : detail == .thumbnail;
    final thumbnailUrl = resolveMediaUrl(image, apiBaseUrl: apiBaseUrl, thumbnail: true);
    final url = small ? thumbnailUrl : resolveMediaUrl(image, apiBaseUrl: apiBaseUrl);
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: url,
        width: width,
        height: height,
        fit: .cover,
        memCacheWidth: cacheWidth,
        fadeInDuration: .zero,
        fadeOutDuration: .zero,
        // The copy a card has just shown stands in until the picture arrives.
        placeholder: url == thumbnailUrl || (!sized && detail == .full)
            ? null
            : (_, _) => CachedNetworkImage(
                imageUrl: thumbnailUrl,
                fit: .cover,
                fadeInDuration: .zero,
                errorWidget: (_, _, _) => const SizedBox.shrink(),
              ),
        errorWidget: (_, _, _) => const AppImageFallback(),
      );
    }

    return const AppImageFallback();
  }
}

@visibleForTesting
class AppImageFallback extends StatelessWidget {
  const AppImageFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_not_supported_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

Future<bool> ensureImagePermission(BuildContext context, ImageSource source) async {
  try {
    final permission = source == .camera ? Permission.camera : Permission.photos;
    PermissionStatus status = await permission.status;
    if (!status.isGranted && !status.isLimited) {
      status = await permission.request();
    }
    if ((status.isDenied || status.isPermanentlyDenied) && source == .gallery) {
      final storageStatus = await Permission.storage.request();
      status = storageStatus;
    }
    final allowed = status.isGranted || status.isLimited;
    if (!allowed && context.mounted) {
      const AppMessenger().show(
        context,
        source == .camera
            ? context.l10n.cameraPermissionRequired
            : context.l10n.photoPermissionRequired,
        action: SnackBarAction(label: context.l10n.settings, onPressed: openAppSettings),
      );
    }
    return allowed;
  } on MissingPluginException catch (error) {
    debugPrint('Permission plugin unavailable, continuing to picker: $error');
    return true;
  }
}
