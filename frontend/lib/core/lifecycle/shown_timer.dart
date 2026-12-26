import 'dart:async';

import 'package:ecommerce_frontend/core/lifecycle/app_shown.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Runs an action once after a delay, but only while somebody can see its
/// result: with the app in the background, or no visible page showing the
/// provider, it waits and runs when that changes.
class ShownTimer {
  ShownTimer(this._ref, Duration delay, this._action) {
    _timer = Timer(delay, _due);
    _removeDispose = _ref.onDispose(cancel);
  }

  final Ref _ref;
  final VoidCallback _action;
  Timer? _timer;
  VoidCallback? _removeDispose;
  VoidCallback? _removeResume;
  ProviderSubscription<bool>? _shown;

  void _due() {
    if (!_ref.mounted) return;
    if (_ref.isPaused || !_ref.read(appShownProvider)) {
      // The provider still counts as paused while it tells of its return.
      _removeResume ??= _ref.onResume(() => scheduleMicrotask(_due));
      _shown ??= _ref.listen(appShownProvider, (_, shown) {
        if (shown) _due();
      });
      return;
    }
    cancel();
    _removeDispose?.call();
    _action();
  }

  void cancel() {
    _timer?.cancel();
    _removeResume?.call();
    _shown?.close();
  }
}
