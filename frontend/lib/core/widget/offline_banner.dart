import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Says above every page that there is no connection, and offers to check
/// again. Screen readers announce it when it appears.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(offlineProvider);
    final colors = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    // The page keeps its place in the tree, and so its state, either way.
    return Column(
      children: [
        if (offline)
          Material(
            key: AppWidgetKeys.offlineBanner,
            color: colors.inverseSurface,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
                child: Row(
                  children: [
                    Icon(Icons.cloud_off_outlined, color: colors.onInverseSurface),
                    AppSpace.gapSm,
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          l10n.offlineNotice,
                          style: TextStyle(color: colors.onInverseSurface),
                        ),
                      ),
                    ),
                    TextButton(
                      key: AppWidgetKeys.offlineCheckButton,
                      style: TextButton.styleFrom(foregroundColor: colors.inversePrimary),
                      onPressed: () => unawaited(ref.read(offlineProvider.notifier).check()),
                      child: Text(l10n.offlineCheck),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          const SizedBox.shrink(),
        Expanded(
          child: MediaQuery.removePadding(context: context, removeTop: offline, child: child),
        ),
      ],
    );
  }
}
