import 'package:ecommerce_frontend/core/constants/api_constants.dart';

/// Uploaded images are stored under content-hash keys such as
/// `images/product/<32 hex>.jpg`, each with a 400 px `-thumb.jpg` sibling.
final _storedImagePattern = RegExp(r'/images/(product|profile|review|legacy)/[0-9a-f]{32}\.jpg$');

/// Turns a stored image reference into a URL the device can load. Local
/// development storage returns API-relative `/media/...` paths; they are
/// resolved against the API origin this app is currently using, so the web
/// app, desktop and the Android emulator (10.0.2.2) all reach the file.
String resolveMediaUrl(String reference, {bool thumbnail = false}) {
  var url = reference;
  if (thumbnail && _storedImagePattern.hasMatch(url)) {
    url = '${url.substring(0, url.length - 4)}-thumb.jpg';
  }
  if (url.startsWith('/media/')) {
    return '${Uri.parse(ApiConstants.activeBaseUrl).origin}$url';
  }
  return url;
}
