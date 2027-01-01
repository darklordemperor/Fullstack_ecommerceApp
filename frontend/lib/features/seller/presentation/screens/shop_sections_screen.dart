import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_sections_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_sections_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_product_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where a shop arranges the top of its page (`/seller/shop-sections`). Every
/// change is saved right away.
class ShopSectionsScreen extends ConsumerStatefulWidget {
  const ShopSectionsScreen({super.key});

  @override
  ConsumerState<ShopSectionsScreen> createState() => _ShopSectionsScreenState();
}

class _ShopSectionsScreenState extends ConsumerState<ShopSectionsScreen> {
  bool _busy = false;

  Future<void> _save(ShopSectionsModel changed) async {
    final context = this.context;
    setState(() => _busy = true);
    final error = await ref.read(myShopSectionsProvider.notifier).save(changed);
    if (!context.mounted) return;
    setState(() => _busy = false);
    if (error == null) return;
    ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
  }

  Future<void> _chooseFeatured(ShopSectionsModel page) async {
    final ids = await ShopProductPicker.show(
      context,
      chosen: page.featured,
      limit: ShopSectionsModel.maxFeatured,
    );
    if (!identical(ids, page.featured)) await _save(page.withFeatured(ids));
  }

  Future<void> _chooseProducts(ShopSectionsModel page, int index) async {
    final section = page.sections[index];
    final ids = await ShopProductPicker.show(
      context,
      chosen: section.productIds,
      limit: ShopSectionsModel.maxSectionProducts,
    );
    if (identical(ids, section.productIds)) return;
    await _save(
      page.withSections([...page.sections]..[index] = (name: section.name, productIds: ids)),
    );
  }

  Future<void> _name(ShopSectionsModel page, [int? index]) async {
    final before = index == null ? null : page.sections[index];
    final name = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'shop-section-name'),
      builder: (_) => ShopSectionNameDialog(
        name: before?.name ?? '',
        taken: (name) => name.toLowerCase() != before?.name.toLowerCase() && page.hasSection(name),
      ),
    );
    if (name == null) return;
    final sections = [...page.sections];
    if (index == null) {
      sections.add((name: name, productIds: const []));
    } else {
      sections[index] = (name: name, productIds: sections[index].productIds);
    }
    await _save(page.withSections(sections));
  }

  void _move(ShopSectionsModel page, int index) {
    final sections = [...page.sections];
    sections.insert(index - 1, sections.removeAt(index));
    unawaited(_save(page.withSections(sections)));
  }

  Future<void> _remove(ShopSectionsModel page, int index) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'remove-shop-section'),
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.shopSectionRemove),
        content: Text(l10n.shopSectionRemoveBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.remove)),
        ],
      ),
    );
    if (confirmed != true) return;
    await _save(page.withSections([...page.sections]..removeAt(index)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.shopSectionsTitle)),
      body: ref
          .watch(myShopSectionsProvider)
          .when(
            loading: () => const AppSkeletonList(rows: 3),
            error: (error, _) => AppErrorState(
              message: friendlyError(error, l10n),
              onRetry: () => ref.invalidate(myShopSectionsProvider),
            ),
            data: (page) => AppSectionedList(
              padding: const EdgeInsets.all(AppSpace.md),
              leading: [
                Text(l10n.shopSectionsIntro),
                AppSpace.gapMd,
                ShopSectionCard(
                  key: AppWidgetKeys.shopFeaturedCard,
                  name: l10n.shopFeatured,
                  products: [for (final id in page.featured) ?page.products[id]?.name],
                  onChoose: _busy ? null : () => unawaited(_chooseFeatured(page)),
                ),
                FilledButton.icon(
                  key: AppWidgetKeys.shopSectionAdd,
                  onPressed: _busy || page.sections.length >= ShopSectionsModel.maxSections
                      ? null
                      : () => unawaited(_name(page)),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.shopSectionAdd),
                ),
                AppSpace.gapSm,
              ],
              itemCount: page.sections.length,
              itemBuilder: (context, index) {
                final section = page.sections[index];
                return ShopSectionCard(
                  key: AppWidgetKeys.shopSectionCard(section.name),
                  name: section.name,
                  products: [for (final id in section.productIds) ?page.products[id]?.name],
                  onChoose: _busy ? null : () => unawaited(_chooseProducts(page, index)),
                  actions: [
                    if (index > 0)
                      IconButton(
                        tooltip: l10n.shopSectionMoveUp,
                        onPressed: _busy ? null : () => _move(page, index),
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                    IconButton(
                      tooltip: l10n.shopSectionRename,
                      onPressed: _busy ? null : () => unawaited(_name(page, index)),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: l10n.shopSectionRemove,
                      onPressed: _busy ? null : () => unawaited(_remove(page, index)),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                );
              },
            ),
          ),
    );
  }
}

/// One group of products with what the shop can do to it.
class ShopSectionCard extends StatelessWidget {
  const ShopSectionCard({
    required this.name,
    required this.products,
    required this.onChoose,
    this.actions = const [],
    super.key,
  });

  final String name;

  /// The names of the products in it.
  final List<String> products;
  final VoidCallback? onChoose;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Text(name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900)),
            AppSpace.gapXs,
            Text(products.isEmpty ? l10n.shopSectionEmpty : products.join(', ')),
            AppSpace.gapSm,
            Wrap(
              alignment: .end,
              crossAxisAlignment: .center,
              children: [
                ...actions,
                TextButton(onPressed: onChoose, child: Text(l10n.shopSectionChoose)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for a section's name.
class ShopSectionNameDialog extends StatefulWidget {
  const ShopSectionNameDialog({required this.name, required this.taken, super.key});

  final String name;

  /// Whether another section already has this name.
  final bool Function(String name) taken;

  @override
  State<ShopSectionNameDialog> createState() => _ShopSectionNameDialogState();
}

class _ShopSectionNameDialogState extends State<ShopSectionNameDialog> {
  late final _name = TextEditingController(text: widget.name);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final name = _name.text.trim();
    if (name.isNotEmpty && !widget.taken(name)) {
      Navigator.pop(context, name);
      return;
    }
    final l10n = context.l10n;
    setState(() => _error = name.isEmpty ? l10n.shopSectionNameMissing : l10n.shopSectionNameTaken);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.name.isEmpty ? l10n.shopSectionAdd : l10n.shopSectionRename),
      content: TextField(
        key: AppWidgetKeys.shopSectionName,
        controller: _name,
        autofocus: true,
        maxLength: ShopSectionsModel.maxNameLength,
        decoration: InputDecoration(labelText: l10n.shopSectionName, errorText: _error),
        onSubmitted: (_) => _done(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.shopSectionNameSave,
          onPressed: _done,
          child: Text(l10n.shopSectionSave),
        ),
      ],
    );
  }
}
