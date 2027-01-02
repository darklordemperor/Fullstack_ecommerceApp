import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/review_photo_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What the review dialog returns: the review and its uploaded photo URLs.
class ReviewDraft {
  const ReviewDraft({
    required this.rating,
    required this.title,
    required this.body,
    required this.photos,
  });

  final int rating;
  final String title;
  final String body;
  final List<String> photos;
}

/// Writes a review of [productId]: rating, title, text and up to three
/// photos, which upload as soon as they are picked.
class ProductReviewDialog extends ConsumerStatefulWidget {
  const ProductReviewDialog({super.key, required this.productId});

  final String productId;

  static Future<ReviewDraft?> open(BuildContext context, String productId) =>
      showDialog<ReviewDraft>(
        context: context,
        routeSettings: const RouteSettings(name: 'write-product-review'),
        builder: (_) => ProductReviewDialog(productId: productId),
      );

  @override
  ConsumerState<ProductReviewDialog> createState() => _ProductReviewDialogState();
}

class _ProductReviewDialogState extends ConsumerState<ProductReviewDialog> {
  final formKey = GlobalKey<FormState>();
  final title = TextEditingController();
  final body = TextEditingController();
  int rating = 5;

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> addPhoto() async {
    final context = this.context;
    final picked = await ref.read(reviewPhotoPickerProvider).pick(context);
    if (picked == null || !context.mounted) return;
    await ref
        .read(reviewPhotoDraftProvider(widget.productId).notifier)
        .add(picked.bytes, picked.name);
  }

  void submit(List<String> photos) {
    if (!(formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      ReviewDraft(rating: rating, title: title.text.trim(), body: body.text.trim(), photos: photos),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draftProvider = reviewPhotoDraftProvider(widget.productId);
    ref.listen(draftProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        ref
            .read(appMessengerProvider)
            .show(context, friendlyError(next.error ?? StateError('Upload failed'), l10n));
      }
    });
    final draft = ref.watch(draftProvider);
    final urls = [for (final photo in draft.photos) photo.url];
    return AlertDialog(
      title: Text(l10n.writeAReview),
      content: SizedBox(
        width: 480,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: rating,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.reviewRatingLabel),
                  items: [
                    for (int value = 5; value >= 1; value--)
                      DropdownMenuItem(value: value, child: Text(l10n.reviewStars(value))),
                  ],
                  onChanged: (value) => setState(() => rating = value ?? 5),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: AppWidgetKeys.reviewTitleField,
                  controller: title,
                  maxLength: 120,
                  decoration: InputDecoration(labelText: l10n.reviewTitleLabel),
                  validator: (value) =>
                      (value?.trim().length ?? 0) < 3 ? l10n.reviewTitleRule : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: AppWidgetKeys.reviewBodyField,
                  controller: body,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 2000,
                  decoration: InputDecoration(labelText: l10n.reviewBodyLabel),
                  validator: (value) =>
                      (value?.trim().length ?? 0) < 10 ? l10n.reviewBodyRule : null,
                ),
                const SizedBox(height: 8),
                ReviewPhotoPickerRow(
                  thumbnails: [for (final photo in draft.photos) photo.thumbnailUrl],
                  uploading: draft.uploading,
                  canAdd: !draft.full,
                  onAdd: addPhoto,
                  onRemove: (index) =>
                      ref.read(draftProvider.notifier).remove(draft.photos[index].url),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.reviewSubmitButton,
          onPressed: draft.uploading ? null : () => submit(urls),
          child: Text(l10n.submit),
        ),
      ],
    );
  }
}

/// The photo part of the review form: uploaded thumbnails with remove
/// buttons, then "Add photo" while fewer than three are attached.
class ReviewPhotoPickerRow extends StatelessWidget {
  const ReviewPhotoPickerRow({
    super.key,
    required this.thumbnails,
    required this.uploading,
    required this.canAdd,
    required this.onAdd,
    required this.onRemove,
  });

  final List<String> thumbnails;
  final bool uploading;
  final bool canAdd;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          l10n.reviewPhotosHint(maxReviewPhotos),
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: .center,
          children: [
            for (int index = 0; index < thumbnails.length; index++)
              Stack(
                key: AppWidgetKeys.reviewDraftPhoto(index),
                clipBehavior: .none,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.all(.circular(10)),
                    child: AppProductImage(
                      image: thumbnails[index],
                      width: 72,
                      height: 72,
                      semanticLabel: l10n.reviewPhotoLabel(index + 1, thumbnails.length),
                    ),
                  ),
                  PositionedDirectional(
                    top: -10,
                    end: -10,
                    child: IconButton.filledTonal(
                      key: AppWidgetKeys.reviewRemovePhoto(index),
                      visualDensity: .compact,
                      iconSize: 16,
                      tooltip: l10n.reviewRemovePhoto,
                      onPressed: uploading ? null : () => onRemove(index),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ],
              ),
            if (uploading)
              Row(
                mainAxisSize: .min,
                children: [
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: Text(l10n.reviewPhotoUploading)),
                ],
              )
            else if (canAdd)
              OutlinedButton.icon(
                key: AppWidgetKeys.reviewAddPhotoButton,
                onPressed: onAdd,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(l10n.reviewAddPhoto),
              ),
          ],
        ),
      ],
    );
  }
}

/// A review's photos as a row of thumbnails; tapping one opens the viewer.
class ReviewPhotoStrip extends StatelessWidget {
  const ReviewPhotoStrip({super.key, required this.photoUrls, required this.thumbnailUrls});

  final List<String> photoUrls;
  final List<String> thumbnailUrls;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (int index = 0; index < thumbnailUrls.length; index++)
          Semantics(
            // Its own element: merged into the text around it, a screen reader
            // could not find the photo.
            container: true,
            button: true,
            label: l10n.reviewPhotoLabel(index + 1, thumbnailUrls.length),
            excludeSemantics: true,
            onTap: () => ReviewPhotoViewer.open(context, photoUrls, index),
            child: InkWell(
              key: AppWidgetKeys.reviewPhotoThumbnail(index),
              borderRadius: .circular(10),
              onTap: () => ReviewPhotoViewer.open(context, photoUrls, index),
              child: ClipRRect(
                borderRadius: const BorderRadius.all(.circular(10)),
                child: AppProductImage(image: thumbnailUrls[index], width: 76, height: 76),
              ),
            ),
          ),
      ],
    );
  }
}

/// Full-screen review photos: swipe between them, pinch to zoom.
class ReviewPhotoViewer extends StatefulWidget {
  const ReviewPhotoViewer({
    super.key,
    required this.photoUrls,
    required this.initialIndex,
    this.label,
  });

  final List<String> photoUrls;
  final int initialIndex;

  /// What screen readers call a photo; "Review photo 1 of 3" when null.
  final String? label;

  static Future<void> open(
    BuildContext context,
    List<String> photoUrls,
    int initialIndex, {
    String? label,
  }) => showDialog<void>(
    context: context,
    routeSettings: const RouteSettings(name: 'review-photos'),
    builder: (_) =>
        ReviewPhotoViewer(photoUrls: photoUrls, initialIndex: initialIndex, label: label),
  );

  @override
  State<ReviewPhotoViewer> createState() => _ReviewPhotoViewerState();
}

class _ReviewPhotoViewerState extends State<ReviewPhotoViewer> {
  late final pages = PageController(initialPage: widget.initialIndex);
  late int index = widget.initialIndex;

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.photoUrls.length;
    return Dialog.fullscreen(
      key: AppWidgetKeys.reviewPhotoViewer,
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          PageView.builder(
            controller: pages,
            itemCount: count,
            onPageChanged: (page) => setState(() => index = page),
            itemBuilder: (context, page) => InteractiveViewer(
              maxScale: 4,
              child: Center(
                child: AppProductImage(
                  image: widget.photoUrls[page],
                  detail: .full,
                  semanticLabel: widget.label ?? context.l10n.reviewPhotoLabel(page + 1, count),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Row(
              children: [
                IconButton(
                  key: AppWidgetKeys.reviewPhotoViewerClose,
                  color: Colors.white,
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
                const Spacer(),
                if (count > 1)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 16),
                    child: Text(
                      '${index + 1} / $count',
                      style: const TextStyle(color: Colors.white, fontWeight: .w800),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
