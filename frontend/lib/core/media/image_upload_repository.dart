import 'dart:typed_data';

/// An image stored by the API: [url] goes into product `images` or is the
/// profile photo; [thumbnailUrl] is the 400 px version.
final class UploadedImage {
  const UploadedImage({
    required this.url,
    required this.thumbnailUrl,
    required this.width,
    required this.height,
  });

  factory UploadedImage.fromJson(Map<String, dynamic> json) => UploadedImage(
    url: json['url'] as String? ?? '',
    thumbnailUrl: json['thumbnail_url'] as String? ?? '',
    width: (json['width'] as num?)?.toInt() ?? 0,
    height: (json['height'] as num?)?.toInt() ?? 0,
  );

  final String url;
  final String thumbnailUrl;
  final int width;
  final int height;
}

/// Uploads photos as multipart files instead of embedding base64 in JSON.
abstract interface class ImageUploadRepository {
  /// Stores a product photo (approved sellers only).
  Future<UploadedImage> uploadProductImage(Uint8List bytes, String fileName);

  /// Stores a photo and makes it the signed-in user's profile image.
  Future<UploadedImage> uploadProfileImage(Uint8List bytes, String fileName);

  /// Stores a photo for the signed-in customer's review of [productId]
  /// (customers with a delivered purchase only).
  Future<UploadedImage> uploadReviewPhoto(String productId, Uint8List bytes, String fileName);
}
