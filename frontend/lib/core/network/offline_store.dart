import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Where [OfflineCache] keeps its text between app starts.
abstract interface class OfflineStore {
  Future<String?> read();
  Future<void> write(String text);
  Future<void> delete();
}

/// One file in the app's cache folder: private to the app, left out of device
/// backups, and free for the system to delete. Browsers have no such folder,
/// so nothing is kept there.
class FileOfflineStore implements OfflineStore {
  const FileOfflineStore();

  static const _fileName = 'offline_answers.json';

  Future<File?> _file() async {
    if (kIsWeb) return null;
    final folder = await getApplicationCacheDirectory();
    return File('${folder.path}/$_fileName');
  }

  @override
  Future<String?> read() async {
    final file = await _file();
    if (file == null || !file.existsSync()) return null;
    return file.readAsString();
  }

  @override
  Future<void> write(String text) async => (await _file())?.writeAsString(text, flush: true);

  @override
  Future<void> delete() async {
    final file = await _file();
    if (file != null && file.existsSync()) await file.delete();
  }
}
