/// Uploaded images are stored under content-hash keys such as
/// `images/product/<32 hex>.jpg`, each with a 400 px `-thumb.jpg` sibling.
final _storedImagePattern = RegExp(
  r'/images/(product|banner|profile|review|legacy)/[0-9a-f]{32}\.jpg$',
);

/// Turns a stored image reference into a URL the device can load. Local
/// development storage returns API-relative `/media/...` paths; they are
/// resolved against the origin of [apiBaseUrl], the API this app is
/// currently using, so the web app, desktop and the Android emulator
/// (10.0.2.2) all reach the file.
String resolveMediaUrl(String reference, {required String apiBaseUrl, bool thumbnail = false}) {
  final url = thumbnail && _storedImagePattern.hasMatch(reference)
      ? '${reference.substring(0, reference.length - 4)}-thumb.jpg'
      : reference;
  if (url.startsWith('/media/')) {
    return '${Uri.parse(apiBaseUrl).origin}$url';
  }
  return url;
}
