import 'dart:typed_data';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_photo_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// A photo in a chat message; tapping it opens it full screen.
class ChatPhotoThumbnail extends StatelessWidget {
  const ChatPhotoThumbnail({super.key, required this.photoUrl, required this.thumbnailUrl});

  final String photoUrl;
  final String thumbnailUrl;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.chatPhoto;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Semantics(
        // Its own element: merged into the text around it, a screen reader
        // could not find the photo.
        container: true,
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: () => ReviewPhotoViewer.open(context, [photoUrl], 0, label: label),
        child: InkWell(
          key: AppWidgetKeys.chatPhotoThumbnail,
          onTap: () => ReviewPhotoViewer.open(context, [photoUrl], 0, label: label),
          child: ClipRRect(
            borderRadius: AppRadius.brMd,
            child: AppProductImage(image: thumbnailUrl, width: 200, height: 200),
          ),
        ),
      ),
    );
  }
}

/// Shows the picked photo and the text that goes with it before sending.
class ChatPhotoPreview extends StatelessWidget {
  const ChatPhotoPreview({super.key, required this.bytes, required this.body});

  final Uint8List bytes;
  final String body;

  static Future<bool> confirm(BuildContext context, Uint8List bytes, String body) async =>
      await showDialog<bool>(
        context: context,
        routeSettings: const RouteSettings(name: 'chat-photo-preview'),
        builder: (_) => ChatPhotoPreview(bytes: bytes, body: body),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.chatSendPhotoTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: .min,
          children: [
            ClipRRect(
              borderRadius: AppRadius.brMd,
              child: Image.memory(
                bytes,
                height: 220,
                fit: .contain,
                semanticLabel: l10n.chatPhoto,
                errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, size: 48),
              ),
            ),
            if (body.isNotEmpty) ...[AppSpace.gapSm, Text(body)],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.chatPhotoSendButton,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.chatSend),
        ),
      ],
    );
  }
}
