import 'dart:typed_data';

import 'package:ecommerce_frontend/core/media/image_upload.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'review_photo_provider.g.dart';

/// The API accepts at most this many photos on one review.
const maxReviewPhotos = 3;

typedef PickedReviewPhoto = ({Uint8List bytes, String name});

/// Picks one photo for a review; widget tests replace it.
abstract interface class ReviewPhotoPicker {
  Future<PickedReviewPhoto?> pick(BuildContext context);
}

/// Picks from the gallery after asking for photo access, scaled down on the
/// device so the upload stays small (the API re-encodes it anyway).
class GalleryReviewPhotoPicker implements ReviewPhotoPicker {
  GalleryReviewPhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedReviewPhoto?> pick(BuildContext context) async {
    if (!await ensureImagePermission(context, ImageSource.gallery)) return null;
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked == null) return null;
    return (
      bytes: await picked.readAsBytes(),
      name: picked.name.isEmpty ? 'review.jpg' : picked.name
    );
  }
}

@riverpod
ReviewPhotoPicker reviewPhotoPicker(Ref ref) => GalleryReviewPhotoPicker();

/// The photos uploaded so far for the review being written.
class ReviewPhotoDraftState {
  const ReviewPhotoDraftState({
    this.photos = const [],
    this.uploading = false,
    this.error,
    this.errorSerial = 0,
  });

  final List<UploadedImage> photos;
  final bool uploading;
  final Object? error;

  /// Increases on each failed upload so the dialog shows every failure once.
  final int errorSerial;

  bool get full => photos.length >= maxReviewPhotos;

  ReviewPhotoDraftState copyWith({
    List<UploadedImage>? photos,
    bool? uploading,
    Object? error,
    int? errorSerial,
  }) =>
      ReviewPhotoDraftState(
        photos: photos ?? this.photos,
        uploading: uploading ?? this.uploading,
        error: error ?? this.error,
        errorSerial: errorSerial ?? this.errorSerial,
      );
}

/// Uploads review photos for one product while its review dialog is open.
/// Photos are stored at once; they reach the review only when it is saved.
@riverpod
class ReviewPhotoDraft extends _$ReviewPhotoDraft {
  @override
  ReviewPhotoDraftState build(String productId) => const ReviewPhotoDraftState();

  Future<void> add(Uint8List bytes, String fileName) async {
    if (state.full || state.uploading) return;
    state = state.copyWith(uploading: true);
    try {
      final uploaded = await ref
          .read(imageUploadRepositoryProvider)
          .uploadReviewPhoto(productId, bytes, fileName);
      if (!ref.mounted) return;
      state = state.copyWith(photos: [...state.photos, uploaded], uploading: false);
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(uploading: false, error: error, errorSerial: state.errorSerial + 1);
    }
  }

  void remove(String url) {
    state = state.copyWith(
      photos: [
        for (final photo in state.photos)
          if (photo.url != url) photo,
      ],
    );
  }
}
