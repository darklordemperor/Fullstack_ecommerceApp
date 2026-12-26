import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Chips narrowing the admin user list by account status. The server
/// applies the status before paging, so every page is filtered.
class AdminUserStatusFilterBar extends ConsumerWidget {
  const AdminUserStatusFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final selected = ref.watch(adminUserStatusFilterProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        children: [
          for (final status in AdminUserStatus.values)
            ChoiceChip(
              key: AppWidgetKeys.adminUserStatus(status.apiValue),
              label: Text(switch (status) {
                .all => l10n.userStatusAll,
                .active => l10n.userStatusActive,
                .banned => l10n.userStatusBanned,
                .admin => l10n.userStatusAdmins,
              }),
              selected: status == selected,
              onSelected: (_) => ref.read(adminUserStatusFilterProvider.notifier).select(status),
            ),
        ],
      ),
    );
  }
}
