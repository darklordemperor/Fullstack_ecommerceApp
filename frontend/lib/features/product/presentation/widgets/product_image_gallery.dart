import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Swipeable product photos with a "page of pages" badge. It turns to
/// [shownImage] whenever that changes, such as when a variant is chosen.
class ProductImageGallery extends StatefulWidget {
  const ProductImageGallery({
    super.key,
    required this.images,
    required this.semanticLabel,
    required this.heroTag,
    this.shownImage,
    this.soldOut = false,
  });

  final List<String> images;
  final String semanticLabel;

  /// Shared with the product card that opened this page.
  final String heroTag;
  final bool soldOut;
  final String? shownImage;

  @override
  State<ProductImageGallery> createState() => _ProductImageGalleryState();
}

class _ProductImageGalleryState extends State<ProductImageGallery> {
  final _pages = PageController();
  int page = 0;

  @override
  void didUpdateWidget(ProductImageGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shown = widget.shownImage;
    if (shown == null || shown == oldWidget.shownImage) return;
    final index = widget.images.indexOf(shown);
    if (index >= 0 && _pages.hasClients) _pages.jumpToPage(index);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    return Stack(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.all(.circular(26)),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: PageView.builder(
              controller: _pages,
              itemCount: images.length,
              onPageChanged: (value) => setState(() => page = value),
              itemBuilder: (_, index) {
                final image = AppProductImage(
                  image: images[index],
                  semanticLabel: widget.semanticLabel,
                );
                // The first photo continues the product card's image.
                return index == 0 ? Hero(tag: widget.heroTag, child: image) : image;
              },
            ),
          ),
        ),
        if (widget.soldOut)
          PositionedDirectional(
            start: AppSpace.md,
            top: AppSpace.md,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error,
                borderRadius: AppRadius.brPill,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.xs),
                child: Text(
                  context.l10n.outOfStock,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: Theme.of(context).colorScheme.onError, fontWeight: .w900),
                ),
              ),
            ),
          ),
        Positioned(
          right: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .6),
              borderRadius: AppRadius.brPill,
            ),
            child: Text(
              '${page + 1}/${images.length}',
              style: const TextStyle(color: Colors.white, fontWeight: .w800),
            ),
          ),
        ),
      ],
    );
  }
}
