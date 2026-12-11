import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce_frontend/features/address/presentation/widgets/address_summary.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Lists the customer's saved addresses (default first) with add, edit,
/// set-default and delete actions.
class AddressBookScreen extends ConsumerWidget {
  const AddressBookScreen({super.key});

  /// Mirrors the backend's address-book limit.
  static const maxAddresses = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final book = ref.watch(addressBookProvider);
    final full = (book.value?.length ?? 0) >= maxAddresses;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.addressBookTitle)),
      floatingActionButton: book.hasValue
          ? FloatingActionButton.extended(
              heroTag: 'address-add',
              key: AppWidgetKeys.addressAddButton,
              tooltip: full ? l10n.addressBookFull : null,
              onPressed: full ? null : () => const AddressFormRoute().push<void>(context),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: Text(l10n.addressAdd),
            )
          : null,
      body: SafeArea(
        child: book.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => AppErrorState(
            message: friendlyError(error),
            onRetry: () => ref.invalidate(addressBookProvider),
          ),
          data: (addresses) {
            if (addresses.isEmpty) {
              return AppEmptyState(
                icon: Icons.location_off_outlined,
                title: l10n.addressEmptyTitle,
                message: l10n.addressEmptyMessage,
              );
            }
            return ResponsiveCenter(
              child: ListView.separated(
                // Leave room so the floating button never covers the last card.
                padding: const EdgeInsets.fromLTRB(AppSpace.md, AppSpace.md, AppSpace.md, 96),
                itemCount: addresses.length + (full ? 1 : 0),
                separatorBuilder: (_, _) => AppSpace.gapSm,
                itemBuilder: (context, index) {
                  if (index == addresses.length) {
                    return Text(l10n.addressBookFull, textAlign: TextAlign.center);
                  }
                  return AddressCard(addressId: addresses[index].id);
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

enum AddressAction { makeDefault, edit, delete }

/// One saved address with its action menu.
class AddressCard extends ConsumerStatefulWidget {
  const AddressCard({super.key, required this.addressId});

  final String addressId;

  @override
  ConsumerState<AddressCard> createState() => _AddressCardState();
}

class _AddressCardState extends ConsumerState<AddressCard> {
  @override
  Widget build(BuildContext context) {
    final address = ref.watch(addressByIdProvider(widget.addressId));
    if (address == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    return Card(
      key: AppWidgetKeys.addressCard(address.id),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.xs, AppSpace.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AddressSummary(
                addressId: address.id,
                onComplete: () => AddressFormRoute(id: address.id).push<void>(context),
              ),
            ),
            PopupMenuButton<AddressAction>(
              key: AppWidgetKeys.addressMenu(address.id),
              tooltip: l10n.addressActions,
              onSelected: _onAction,
              itemBuilder: (context) => [
                if (!address.isDefault)
                  PopupMenuItem(
                    value: AddressAction.makeDefault,
                    child: Text(l10n.addressSetDefault),
                  ),
                PopupMenuItem(value: AddressAction.edit, child: Text(l10n.addressEdit)),
                PopupMenuItem(value: AddressAction.delete, child: Text(l10n.addressDelete)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onAction(AddressAction action) async {
    final context = this.context;
    final notifier = ref.read(addressBookProvider.notifier);
    final l10n = context.l10n;
    final messenger = ref.read(appMessengerProvider).of(context);
    try {
      switch (action) {
        case AddressAction.edit:
          await AddressFormRoute(id: widget.addressId).push<void>(context);
        case AddressAction.makeDefault:
          await notifier.makeDefault(widget.addressId);
        case AddressAction.delete:
          if (!await _confirmDelete()) return;
          await notifier.delete(widget.addressId);
          messenger.show(l10n.addressDeleted);
      }
    } on Exception catch (error) {
      messenger.show(friendlyError(error));
    }
  }

  Future<bool> _confirmDelete() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'address-delete-confirm'),
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.addressDeleteConfirmTitle),
        content: Text(l10n.addressDeleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.addressCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.addressDelete),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }
}
