import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_staff.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_staff_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/staff_permission_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The shop the user works for and the invitations to answer (`/shop-work`).
class ShopWorkScreen extends ConsumerStatefulWidget {
  const ShopWorkScreen({super.key});

  @override
  ConsumerState<ShopWorkScreen> createState() => _ShopWorkScreenState();
}

class _ShopWorkScreenState extends ConsumerState<ShopWorkScreen> {
  bool _busy = false;

  Future<void> _run(Future<Object?> Function(MyShopWork) change) async {
    final context = this.context;
    setState(() => _busy = true);
    final error = await change(ref.read(myShopWorkProvider.notifier));
    if (!context.mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.shopWorkTitle)),
      body: ref
          .watch(myShopWorkProvider)
          .when(
            loading: () => const AppSkeletonList(rows: 2),
            error: (error, _) => AppErrorState(
              message: friendlyError(error, l10n),
              onRetry: () => ref.invalidate(myShopWorkProvider),
            ),
            data: (work) => work.membership == null && work.invitations.isEmpty
                ? AppEmptyState(
                    icon: Icons.badge_outlined,
                    title: l10n.shopWorkEmpty,
                    message: l10n.shopWorkEmptyHint,
                  )
                : AppSectionedList(
                    padding: const EdgeInsets.all(AppSpace.md),
                    leading: [
                      if (work.membership case final membership?)
                        ShopWorkCard(
                          member: membership,
                          title: l10n.shopWorkAt(membership.shopName),
                          actions: [
                            OutlinedButton(
                              onPressed: _busy
                                  ? null
                                  : () => _run((mine) => mine.leave(membership.id)),
                              child: Text(l10n.shopWorkLeave),
                            ),
                          ],
                        ),
                    ],
                    itemCount: work.invitations.length,
                    itemBuilder: (context, index) {
                      final invitation = work.invitations[index];
                      return ShopWorkCard(
                        member: invitation,
                        title: l10n.shopWorkInvitation(invitation.shopName),
                        actions: [
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _run((mine) => mine.leave(invitation.id)),
                            child: Text(l10n.shopWorkDecline),
                          ),
                          // One shop at a time.
                          FilledButton(
                            onPressed: _busy || work.membership != null
                                ? null
                                : () => _run((mine) => mine.accept(invitation.id)),
                            child: Text(l10n.shopWorkAccept),
                          ),
                        ],
                      );
                    },
                  ),
          ),
    );
  }
}

class ShopWorkCard extends StatelessWidget {
  const ShopWorkCard({super.key, required this.member, required this.title, required this.actions});

  final ShopStaffMember member;
  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            AppSpace.gapSm,
            Text(l10n.shopWorkMay(staffPermissionsText(l10n, member.permissions))),
            AppSpace.gapSm,
            Text(l10n.shopWorkLogged, style: Theme.of(context).textTheme.bodySmall),
            AppSpace.gapMd,
            Wrap(alignment: .end, spacing: AppSpace.sm, runSpacing: AppSpace.sm, children: actions),
          ],
        ),
      ),
    );
  }
}
