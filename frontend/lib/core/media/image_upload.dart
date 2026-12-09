import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'image_upload.g.dart';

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

class DioImageUploadRepository implements ImageUploadRepository {
  DioImageUploadRepository(this._dio);

  final Dio _dio;

  @override
  Future<UploadedImage> uploadProductImage(Uint8List bytes, String fileName) =>
      _upload('/seller/images', bytes, fileName);

  @override
  Future<UploadedImage> uploadProfileImage(Uint8List bytes, String fileName) =>
      _upload('/users/me/profile-image', bytes, fileName);

  @override
  Future<UploadedImage> uploadReviewPhoto(String productId, Uint8List bytes, String fileName) =>
      _upload('/products/$productId/reviews/photos', bytes, fileName);

  Future<UploadedImage> _upload(String path, Uint8List bytes, String fileName) async {
    final response = await _dio.post<Object?>(
      path,
      data: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: fileName)}),
    );
    return UploadedImage.fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}

// Kept alive like the Dio client it wraps: the signed-in session (also kept
// alive) uploads the registration photo through it.
@Riverpod(keepAlive: true)
ImageUploadRepository imageUploadRepository(Ref ref) =>
    DioImageUploadRepository(ref.watch(dioProvider));
