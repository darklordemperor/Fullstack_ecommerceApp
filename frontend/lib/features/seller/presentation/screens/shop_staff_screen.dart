import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_staff.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_staff_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/staff_permission_widgets.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The people who work for the shop and what they did (`/seller/staff`).
class ShopStaffScreen extends StatelessWidget {
  const ShopStaffScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(),
          title: Text(l10n.staffTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.staffPeopleTab),
              Tab(text: l10n.staffActivityTab),
            ],
          ),
        ),
        body: const TabBarView(children: [ShopStaffPeople(), ShopStaffActivityList()]),
      ),
    );
  }
}

class ShopStaffPeople extends ConsumerStatefulWidget {
  const ShopStaffPeople({super.key});

  @override
  ConsumerState<ShopStaffPeople> createState() => _ShopStaffPeopleState();
}

class _ShopStaffPeopleState extends ConsumerState<ShopStaffPeople> {
  bool _busy = false;

  Future<void> _run(String done, Future<Object?> Function(ShopStaffList) change) async {
    final context = this.context;
    setState(() => _busy = true);
    final error = await change(ref.read(shopStaffListProvider.notifier));
    if (!context.mounted) return;
    setState(() => _busy = false);
    ref
        .read(appMessengerProvider)
        .show(context, error == null ? done : friendlyError(error, context.l10n));
  }

  Future<void> _invite() async {
    final context = this.context;
    final l10n = context.l10n;
    final draft = await StaffPermissionDialog.show(context);
    if (draft == null || !context.mounted) return;
    await _run(l10n.staffInvited, (staff) => staff.invite(draft.email, draft.permissions));
  }

  Future<void> _edit(ShopStaffMember member) async {
    final context = this.context;
    final l10n = context.l10n;
    final draft = await StaffPermissionDialog.show(context, member: member);
    if (draft == null || !context.mounted) return;
    await _run(l10n.staffSaved, (staff) => staff.setPermissions(member.id, draft.permissions));
  }

  Future<void> _remove(ShopStaffMember member) async {
    final context = this.context;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'remove-staff'),
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.staffRemoveTitle),
        content: Text(l10n.staffRemoveBody(member.email)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.remove)),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _run(l10n.staffRemoved, (staff) => staff.remove(member.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ref
        .watch(shopStaffListProvider)
        .when(
          loading: () => const AppSkeletonList(rows: 3),
          error: (error, _) => AppErrorState(
            message: friendlyError(error, l10n),
            onRetry: () => ref.invalidate(shopStaffListProvider),
          ),
          data: (staff) => AppSectionedList(
            padding: const EdgeInsets.all(AppSpace.md),
            leading: [
              Text(l10n.staffIntro),
              AppSpace.gapMd,
              FilledButton.icon(
                onPressed: _busy ? null : _invite,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: Text(l10n.staffInvite),
              ),
              AppSpace.gapMd,
            ],
            itemCount: staff.length,
            itemBuilder: (context, index) {
              final member = staff[index];
              return Card(
                child: ListTile(
                  title: Text(member.name.isEmpty ? member.email : member.name),
                  subtitle: Text(
                    [
                      if (member.name.isNotEmpty) member.email,
                      if (!member.active) l10n.staffWaiting,
                      staffPermissionsText(l10n, member.permissions),
                    ].join('\n'),
                  ),
                  onTap: _busy ? null : () => _edit(member),
                  trailing: IconButton(
                    tooltip: l10n.staffRemoveTitle,
                    icon: const Icon(Icons.person_remove_outlined),
                    onPressed: _busy ? null : () => _remove(member),
                  ),
                ),
              );
            },
          ),
        );
  }
}

class ShopStaffActivityList extends ConsumerWidget {
  const ShopStaffActivityList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ref
        .watch(staffActivityLogProvider)
        .when(
          loading: () => const AppSkeletonList(),
          error: (error, _) => AppErrorState(
            message: friendlyError(error, l10n),
            onRetry: () => ref.invalidate(staffActivityLogProvider),
          ),
          data: (page) => page.items.isEmpty
              ? AppEmptyState(
                  icon: Icons.history_rounded,
                  title: l10n.staffActivityEmpty,
                  message: l10n.staffActivityHint,
                )
              : RefreshIndicator(
                  onRefresh: () => ref.refresh(staffActivityLogProvider.future),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(AppSpace.md),
                    itemCount: page.items.length + 1,
                    itemBuilder: (context, index) {
                      if (index == page.items.length) {
                        return AppLoadMoreFooter(
                          hasMore: page.hasMore,
                          loading: page.loadingMore,
                          failed: page.loadMoreFailed,
                          onLoadMore: () => ref.read(staffActivityLogProvider.notifier).loadMore(),
                        );
                      }
                      final activity = page.items[index];
                      return ListTile(
                        title: Text(staffActionText(l10n, activity)),
                        subtitle: Text(
                          l10n.joinedFacts(
                            activity.name,
                            activity.createdAt.mediumDateTime24(
                              Localizations.localeOf(context).toLanguageTag(),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        );
  }
}

/// What was done; orders also show their short number.
String staffActionText(AppLocalizations l10n, StaffActivity activity) {
  final action = l10n.staffAction(activity.action);
  final id = activity.targetId;
  final order = const {'order_updated', 'packing_slip_downloaded'}.contains(activity.action);
  if (!order || id.length < 8) return action;
  return l10n.joinedFacts(action, '#${id.substring(id.length - 8).toUpperCase()}');
}
