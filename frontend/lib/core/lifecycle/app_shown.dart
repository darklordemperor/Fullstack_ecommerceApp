import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_shown.g.dart';

/// Whether the app is on screen, rather than behind another one.
@Riverpod(keepAlive: true)
class AppShown extends _$AppShown {
  @override
  bool build() {
    final listener = AppLifecycleListener(onShow: () => state = true, onHide: () => state = false);
    ref.onDispose(listener.dispose);
    return switch (WidgetsBinding.instance.lifecycleState) {
      .hidden || .paused || .detached => false,
      .resumed || .inactive || null => true,
    };
  }
}
