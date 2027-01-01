import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce_frontend/features/address/presentation/widgets/address_summary.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Checkout's "Deliver to" card. Shows the chosen or default entry and opens
/// [CheckoutAddressSheet] to change it. Accounts without a book but with the
/// legacy free-text address can still check out (the API falls back to it);
/// they are offered to save a full address instead.
class CheckoutAddressSection extends ConsumerWidget {
  const CheckoutAddressSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final book = ref.watch(addressBookProvider);
    final selectedId = ref.watch(checkoutAddressSelectionProvider);
    final legacyAddress = ref.watch(authProvider.select((auth) => auth.user?.address ?? ''));
    final fullName = ref.watch(authProvider.select((auth) => auth.user?.fullName ?? ''));
    final resolved = resolveCheckoutAddress(book.value ?? const [], selectedId);

    final Widget content;
    if (book.isLoading && !book.hasValue) {
      content = const Padding(
        padding: EdgeInsets.all(AppSpace.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (resolved != null) {
      content = InkWell(
        onTap: () => _choose(context, ref, resolved.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.sm, AppSpace.md),
          child: Row(
            crossAxisAlignment: .start,
            children: [
              Icon(Icons.location_on_outlined, color: theme.colorScheme.primary),
              AppSpace.gapMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(l10n.checkoutDeliverTo, style: theme.textTheme.labelLarge),
                    AppSpace.gapXs,
                    AddressSummary(
                      addressId: resolved.id,
                      showDefaultBadge: false,
                      onComplete: () => AddressFormRoute(id: resolved.id).push<void>(context),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _choose(context, ref, resolved.id),
                child: Text(l10n.checkoutChangeAddress),
              ),
            ],
          ),
        ),
      );
    } else {
      final hasLegacy = legacyAddress.trim().isNotEmpty;
      content = Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              crossAxisAlignment: .start,
              children: [
                Icon(
                  hasLegacy ? Icons.location_on_outlined : Icons.location_off_outlined,
                  color: hasLegacy ? theme.colorScheme.primary : theme.colorScheme.error,
                ),
                AppSpace.gapMd,
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Text(l10n.checkoutDeliverTo, style: theme.textTheme.labelLarge),
                      AppSpace.gapXs,
                      if (hasLegacy) ...[
                        Text(fullName, style: theme.textTheme.titleSmall),
                        Text(legacyAddress),
                        AppSpace.gapXs,
                        Text(l10n.checkoutLegacyAddressHint, style: theme.textTheme.bodySmall),
                      ] else
                        Text(
                          book.hasError
                              ? friendlyError(book.error!, l10n)
                              : l10n.checkoutAddressRequired,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            AppSpace.gapSm,
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: book.hasError
                  ? TextButton(
                      onPressed: () => ref.invalidate(addressBookProvider),
                      child: Text(l10n.addressRetry),
                    )
                  : FilledButton.tonalIcon(
                      onPressed: () => const AddressFormRoute().push<void>(context),
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: Text(l10n.addressAdd),
                    ),
            ),
          ],
        ),
      );
    }
    return Card(key: AppWidgetKeys.checkoutAddressCard, child: content);
  }

  Future<void> _choose(BuildContext context, WidgetRef ref, String selectedId) => chooseAddress(
    context,
    selectedId: selectedId,
    onSelected: ref.read(checkoutAddressSelectionProvider.notifier).select,
  );
}

/// Lets the customer choose an entry of the address book, or go to the book.
Future<void> chooseAddress(
  BuildContext context, {
  required String selectedId,
  required ValueChanged<String> onSelected,
}) async {
  final next = await showModalBottomSheet<CheckoutAddressNext>(
    context: context,
    routeSettings: const RouteSettings(name: 'checkout-address-picker'),
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => CheckoutAddressSheet(selectedId: selectedId, onSelected: onSelected),
  );
  // The sheet has closed; open the page it asked for.
  if (next == null || !context.mounted) return;
  switch (next) {
    case .manage:
      await const AddressBookRoute().push<void>(context);
    case .add:
      await const AddressFormRoute().push<void>(context);
  }
}

/// Where the checkout address sheet sends the customer after it closes.
enum CheckoutAddressNext { manage, add }

/// Bottom sheet listing the address book. Tapping an entry selects it for one
/// checkout or order only; the default is changed in the book.
class CheckoutAddressSheet extends ConsumerWidget {
  const CheckoutAddressSheet({required this.selectedId, required this.onSelected, super.key});

  /// The address chosen when the sheet opened; choosing another closes it.
  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final book = ref.watch(addressBookProvider.select((state) => state.value)) ?? const [];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (context, controller) => AppSectionedList(
        controller: controller,
        padding: const EdgeInsets.only(left: AppSpace.lg, right: AppSpace.lg, bottom: AppSpace.lg),
        leading: [
          Text(
            l10n.checkoutChooseAddress,
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: .w800),
          ),
          AppSpace.gapMd,
        ],
        itemCount: book.length,
        itemBuilder: (context, index) {
          final address = book[index];
          return Card(
            key: AppWidgetKeys.checkoutAddressOption(address.id),
            child: InkWell(
              onTap: () {
                Navigator.of(context).pop();
                onSelected(address.id);
              },
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.md),
                child: Row(
                  crossAxisAlignment: .start,
                  children: [
                    Icon(
                      address.id == selectedId
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: theme.colorScheme.primary,
                    ),
                    AppSpace.gapMd,
                    Expanded(child: AddressSummary(addressId: address.id)),
                  ],
                ),
              ),
            ),
          );
        },
        trailing: [
          AppSpace.gapSm,
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            alignment: .end,
            children: [
              OutlinedButton.icon(
                key: AppWidgetKeys.checkoutManageAddressesButton,
                onPressed: () => Navigator.of(context).pop(CheckoutAddressNext.manage),
                icon: const Icon(Icons.edit_location_alt_outlined),
                label: Text(l10n.checkoutManageAddresses),
              ),
              FilledButton.tonalIcon(
                onPressed: () => Navigator.of(context).pop(CheckoutAddressNext.add),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: Text(l10n.addressAdd),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
