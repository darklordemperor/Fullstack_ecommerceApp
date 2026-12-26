import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/home/presentation/providers/tab_badges_provider.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_target.dart';
import 'package:ecommerce_frontend/features/push/presentation/providers/push_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Mounts root push listeners inside the app shell builder so [ShopApp] stays
/// declarative: foreground messages show a snackbar whose Open action, like a
/// tapped push, records a target that [PushTargetListener] in the signed-in
/// shell opens with typed routes.
class PushBootstrap extends ConsumerWidget {
  const PushBootstrap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep the lifecycle notifier active for the lifetime of the app shell.
    ref.watch(pushLifecycleProvider.select((state) => state.registeredToken));

    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next is Authenticated) {
        final switchedUser = previous is! Authenticated || previous.user.id != next.user.id;
        if (switchedUser) {
          unawaited(ref.read(pushLifecycleProvider.notifier).syncForSignedInUser());
        }
      }
    });

    ref.listen<int>(pushLifecycleProvider.select((state) => state.foregroundSerial), (
      previous,
      next,
    ) {
      if (next <= (previous ?? 0)) return;
      final message = ref.read(pushLifecycleProvider).lastForegroundMessage;
      if (message == null) return;
      ref.invalidate(notificationsProvider);
      unawaited(ref.read(tabBadgesProvider.notifier).reload());
      final text = message.displayText;
      if (text.isEmpty) return;
      final l10n = context.l10n;
      final target = PushTarget.fromData(message.data);
      ref
          .read(appMessengerProvider)
          .show(
            context,
            text,
            action: SnackBarAction(
              label: l10n.pushOpenAction,
              onPressed: () => ref.read(pushLifecycleProvider.notifier).openTarget(target),
            ),
          );
    });

    return child;
  }
}
