import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'session_epoch.g.dart';

/// Changes whenever the authenticated identity changes.
///
/// User-scoped providers watch this value so Riverpod discards data belonging
/// to the previous account without coupling auth to every feature provider.
@Riverpod(keepAlive: true)
class SessionEpoch extends _$SessionEpoch {
  @override
  int build() => 0;

  void advance() => state++;
}
