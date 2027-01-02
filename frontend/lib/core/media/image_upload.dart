import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/media/image_upload_repository.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

export 'package:ecommerce_frontend/core/media/image_upload_repository.dart';

part 'image_upload.g.dart';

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
    return .fromJson(apiPayload<Map<String, dynamic>>(response));
  }
}

// Kept alive like the Dio client it wraps: the signed-in session (also kept
// alive) uploads the registration photo through it.
@Riverpod(keepAlive: true)
ImageUploadRepository imageUploadRepository(Ref ref) =>
    DioImageUploadRepository(ref.watch(dioProvider));
