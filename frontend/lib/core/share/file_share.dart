import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';

part 'file_share.g.dart';

/// Hands an in-memory file to the platform share sheet, where the user can
/// save it to their files or send it to another app.
abstract interface class FileShareGateway {
  Future<ShareResult> shareFile({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    required Rect origin,
    String? subject,
  });
}

class NativeFileShareGateway implements FileShareGateway {
  const NativeFileShareGateway();

  @override
  Future<ShareResult> shareFile({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    required Rect origin,
    String? subject,
  }) {
    // share_plus writes in-memory files to the app's temporary directory
    // before handing them to the share sheet.
    return SharePlus.instance.share(
      ShareParams(
        subject: subject,
        files: [XFile.fromData(bytes, mimeType: mimeType, name: fileName)],
        fileNameOverrides: [fileName],
        sharePositionOrigin: origin,
      ),
    );
  }
}

@riverpod
FileShareGateway fileShareGateway(Ref ref) => const NativeFileShareGateway();
