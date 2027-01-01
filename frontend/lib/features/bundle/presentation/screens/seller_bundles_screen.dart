import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/bundle/domain/entities/bundle_models.dart';
import 'package:ecommerce_frontend/features/bundle/presentation/providers/bundle_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_product_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where a shop sells products together for less (`/seller/bundles`).
class SellerBundlesScreen extends ConsumerWidget {
  const SellerBundlesScreen({super.key});

  Future<void> _remove(BuildContext context, WidgetRef ref, SellerBundleModel bundle) async {
    final l10n = context.l10n;
    final messenger = ref.read(appMessengerProvider).of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'remove-bundle'),
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.bundleRemove),
        content: Text(l10n.bundleRemoveBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.remove)),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(myBundlesProvider.notifier).remove(bundle.id);
    } catch (error) {
      messenger.show(friendlyError(error, l10n));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.bundlesTitle)),
      body: ref
          .watch(myBundlesProvider)
          .when(
            loading: () => const AppSkeletonList(rows: 3),
            error: (error, _) => AppErrorState(
              message: friendlyError(error, l10n),
              onRetry: () => ref.invalidate(myBundlesProvider),
            ),
            data: (bundles) => AppSectionedList(
              padding: const EdgeInsets.all(AppSpace.md),
              leading: [
                Text(l10n.bundlesIntro),
                AppSpace.gapMd,
                FilledButton.icon(
                  key: AppWidgetKeys.bundleCreate,
                  onPressed: bundles.length >= SellerBundleModel.maxPerShop
                      ? null
                      : () => unawaited(
                          showDialog<void>(
                            context: context,
                            routeSettings: const RouteSettings(name: 'create-bundle'),
                            builder: (_) => const CreateBundleDialog(),
                          ),
                        ),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.bundleCreate),
                ),
                AppSpace.gapSm,
              ],
              itemCount: bundles.length,
              itemBuilder: (context, index) {
                final bundle = bundles[index];
                return Card(
                  child: ListTile(
                    title: Text(l10n.bundleOfferTitle(bundle.name, bundle.discountPercent)),
                    subtitle: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Text(bundle.content),
                        if (bundle.isBroken) Text(l10n.bundleBroken),
                      ],
                    ),
                    trailing: IconButton(
                      tooltip: l10n.bundleRemove,
                      onPressed: () => unawaited(_remove(context, ref, bundle)),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ),
                );
              },
            ),
          ),
    );
  }
}

/// Asks for a new bundle's name, percentage and products.
class CreateBundleDialog extends ConsumerStatefulWidget {
  const CreateBundleDialog({super.key});

  @override
  ConsumerState<CreateBundleDialog> createState() => _CreateBundleDialogState();
}

class _CreateBundleDialogState extends ConsumerState<CreateBundleDialog> {
  final _name = TextEditingController();
  final _percent = TextEditingController(text: '10');
  List<String> _products = const [];
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _percent.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final context = this.context;
    final ids = await ShopProductPicker.show(
      context,
      chosen: _products,
      limit: SellerBundleModel.maxProducts,
    );
    if (!context.mounted) return;
    setState(() => _products = ids);
  }

  Future<void> _save() async {
    final context = this.context;
    final l10n = context.l10n;
    final name = _name.text.trim();
    final percent = int.tryParse(_percent.text) ?? 0;
    if (name.isEmpty ||
        percent < 1 ||
        percent > SellerBundleModel.maxPercent ||
        _products.length < SellerBundleModel.minProducts) {
      setState(() => _error = l10n.bundleInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(myBundlesProvider.notifier)
          .create(name: name, productIds: _products, discountPercent: percent);
      if (!context.mounted) return;
      Navigator.pop(context);
    } catch (error) {
      if (!context.mounted) return;
      setState(() {
        _busy = false;
        _error = friendlyError(error, l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = _error;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.bundleCreate),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          TextField(
            key: AppWidgetKeys.bundleName,
            controller: _name,
            maxLength: SellerBundleModel.maxNameLength,
            decoration: InputDecoration(labelText: l10n.bundleName),
          ),
          TextField(
            key: AppWidgetKeys.bundlePercent,
            controller: _percent,
            keyboardType: .number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: l10n.bundlePercent),
          ),
          AppSpace.gapMd,
          OutlinedButton(
            key: AppWidgetKeys.bundleProducts,
            onPressed: _busy ? null : () => unawaited(_choose()),
            child: Text(l10n.bundleProducts(_products.length)),
          ),
          if (error != null) ...[
            AppSpace.gapSm,
            Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.bundleSave,
          onPressed: _busy ? null : () => unawaited(_save()),
          child: Text(l10n.create),
        ),
      ],
    );
  }
}
