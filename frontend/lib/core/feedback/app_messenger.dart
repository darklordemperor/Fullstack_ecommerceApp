import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_messenger.g.dart';

/// Owns how short messages (snack bars) are shown, so screens ask for a
/// message instead of driving the [ScaffoldMessenger] themselves. A new
/// message replaces the one on screen.
class AppMessenger {
  const AppMessenger();

  /// Captures the messenger for [context] now, so a message can still be
  /// shown after an `await` even if the calling widget has gone.
  AppMessages of(BuildContext context) => AppMessages(ScaffoldMessenger.maybeOf(context));

  /// Shows [message] in the nearest messenger of [context].
  void show(
    BuildContext context,
    String message, {
    SnackBarAction? action,
    Duration? duration,
  }) =>
      of(context).show(message, action: action, duration: duration);
}

/// Messages for one captured [ScaffoldMessengerState].
class AppMessages {
  const AppMessages(this._messenger);

  final ScaffoldMessengerState? _messenger;

  void show(String message, {SnackBarAction? action, Duration? duration}) {
    final messenger = _messenger;
    if (messenger == null || !messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: action,
          duration: duration ?? const Duration(milliseconds: 4000),
        ),
      );
  }

  /// Removes every queued and visible message.
  void clear() {
    final messenger = _messenger;
    if (messenger == null || !messenger.mounted) return;
    messenger.clearSnackBars();
  }
}

@Riverpod(keepAlive: true)
AppMessenger appMessenger(Ref ref) => const AppMessenger();
