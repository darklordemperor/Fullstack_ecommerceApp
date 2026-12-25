import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/num_extensions.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/flash_sale/domain/entities/flash_sale_model.dart';
import 'package:ecommerce_frontend/features/flash_sale/presentation/providers/flash_sale_provider.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The seller's flash sales: status, units sold and the window, with
/// cancel, and a button to schedule a new one.
class SellerFlashSalesTab extends ConsumerWidget {
  const SellerFlashSalesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    ref.listen(flashSaleEditorProvider, (previous, next) {
      if (next.errorSerial != (previous?.errorSerial ?? 0)) {
        final error = next.error ?? StateError('Flash sale failed');
        ref.read(appMessengerProvider).show(context, friendlyError(error, l10n));
      }
      if (next.cancelledSerial != (previous?.cancelledSerial ?? 0)) {
        ref.read(appMessengerProvider).show(context, l10n.flashSaleCancelledMessage);
      }
    });
    final sales = ref.watch(sellerFlashSalesProvider);
    final busy = ref.watch(flashSaleEditorProvider.select((state) => state.running));
    final newSale = FilledButton.icon(
      key: AppWidgetKeys.sellerNewFlashSaleButton,
      onPressed: busy ? null : () => FlashSaleFormDialog.open(context),
      icon: const Icon(Icons.bolt_rounded),
      label: Text(l10n.newFlashSale),
    );
    return sales.when(
      loading: () => const AppSkeletonList(),
      error: (error, _) => AppErrorState(
        message: friendlyError(error, l10n),
        onRetry: () => ref.invalidate(sellerFlashSalesProvider),
      ),
      data: (page) {
        if (page.items.isEmpty) {
          return AppEmptyState(
            icon: Icons.bolt_outlined,
            title: l10n.sellerFlashSalesTab,
            message: l10n.noSellerFlashSales,
            action: newSale,
          );
        }
        return ListView(
          padding: const EdgeInsets.all(AppSpace.md),
          children: [
            Align(alignment: AlignmentDirectional.centerStart, child: newSale),
            AppSpace.gapSm,
            for (final sale in page.items)
              SellerFlashSaleCard(
                id: sale.id,
                productName: sale.productName,
                status: sale.status,
                discountPercent: sale.discountPercent,
                soldUnits: sale.soldUnits,
                quantityLimit: sale.quantityLimit,
                perCustomerLimit: sale.perCustomerLimit,
                startsAt: sale.startsAt,
                endsAt: sale.endsAt,
                onCancel: sale.canCancel && !busy
                    ? () => ref.read(flashSaleEditorProvider.notifier).cancel(sale.id)
                    : null,
              ),
            AppLoadMoreFooter(
              hasMore: page.hasMore,
              loading: page.loadingMore,
              failed: page.loadMoreFailed,
              onLoadMore: () => ref.read(sellerFlashSalesProvider.notifier).loadMore(),
            ),
          ],
        );
      },
    );
  }
}

class SellerFlashSaleCard extends StatelessWidget {
  const SellerFlashSaleCard({
    required this.id,
    required this.productName,
    required this.status,
    required this.discountPercent,
    required this.soldUnits,
    required this.quantityLimit,
    required this.perCustomerLimit,
    required this.startsAt,
    required this.endsAt,
    required this.onCancel,
    super.key,
  });

  final String id;
  final String productName;
  final String status;
  final int discountPercent;
  final int soldUnits;
  final int quantityLimit;
  final int perCustomerLimit;
  final DateTime startsAt;
  final DateTime endsAt;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).toLanguageTag();
    final statusLabel = switch (status) {
      'active' => l10n.flashSaleStatusActive,
      'sold_out' => l10n.flashSaleStatusSoldOut,
      'ended' => l10n.flashSaleStatusEnded,
      'cancelled' => l10n.flashSaleStatusCancelled,
      _ => l10n.flashSaleStatusScheduled,
    };
    final running = status == 'active';
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.xs,
              crossAxisAlignment: .center,
              children: [
                Text(productName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: .w800)),
                Text(
                  statusLabel,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: running ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                    fontWeight: .w800,
                  ),
                ),
              ],
            ),
            AppSpace.gapXs,
            Text(
              [
                '-$discountPercent%',
                l10n.flashSaleSold(soldUnits, quantityLimit),
                l10n.flashSalePerCustomer(perCustomerLimit),
              ].join(' · '),
            ),
            Text(
              '${startsAt.shortDateTime24(language)} – ${endsAt.shortDateTime24(language)}',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            if (onCancel case final cancel?)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  key: AppWidgetKeys.sellerCancelFlashSale(id),
                  onPressed: cancel,
                  child: Text(l10n.cancelFlashSale),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Schedules a flash sale on one of the seller's loaded products.
class FlashSaleFormDialog extends ConsumerStatefulWidget {
  const FlashSaleFormDialog({super.key});

  static Future<void> open(BuildContext context) => showDialog<void>(
    context: context,
    routeSettings: const RouteSettings(name: 'seller-new-flash-sale'),
    builder: (_) => const FlashSaleFormDialog(),
  );

  /// The lengths a seller can pick, within the 15 minute to 7 day range.
  static const durations = [
    Duration(hours: 1),
    Duration(hours: 6),
    Duration(days: 1),
    Duration(days: 3),
    Duration(days: 7),
  ];

  @override
  ConsumerState<FlashSaleFormDialog> createState() => _FlashSaleFormDialogState();
}

class _FlashSaleFormDialogState extends ConsumerState<FlashSaleFormDialog> {
  final formKey = GlobalKey<FormState>();
  final discount = TextEditingController(text: '20');
  final units = TextEditingController(text: '10');
  final perCustomer = TextEditingController(text: '2');
  String? productId;
  DateTime? startsLater;
  Duration duration = FlashSaleFormDialog.durations[2];

  @override
  void dispose() {
    discount.dispose();
    units.dispose();
    perCustomer.dispose();
    super.dispose();
  }

  String? rangeError(String? text, int min, int max) {
    final value = int.tryParse(text?.trim() ?? '');
    if (value == null || value < min || value > max) {
      return context.l10n.flashSaleNumberRange(min, max);
    }
    return null;
  }

  Future<void> pickStart() async {
    final context = this.context;
    final now = DateTimeX.nowLocal();
    final day = await showDatePicker(
      context: context,
      routeSettings: const RouteSettings(name: 'flash-sale-start-date'),
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
      initialDate: startsLater ?? now,
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      routeSettings: const RouteSettings(name: 'flash-sale-start-time'),
      initialTime: .fromDateTime(startsLater ?? now.add(const Duration(hours: 1))),
    );
    if (!context.mounted) return;
    if (time == null) return;
    setState(() => startsLater = DateTime(day.year, day.month, day.day, time.hour, time.minute));
  }

  Future<void> save() async {
    final context = this.context;
    final chosen = productId;
    if (!(formKey.currentState?.validate() ?? false) || chosen == null) return;
    final before = ref.read(flashSaleEditorProvider).createdSerial;
    await ref
        .read(flashSaleEditorProvider.notifier)
        .create(
          FlashSaleDraft(
            productId: chosen,
            discountPercent: .parse(discount.text.trim()),
            quantityLimit: .parse(units.text.trim()),
            perCustomerLimit: .parse(perCustomer.text.trim()),
            startsAt: startsLater ?? .now(),
            duration: duration,
          ),
        );
    if (!context.mounted) return;
    if (ref.read(flashSaleEditorProvider).createdSerial != before) {
      ref.read(appMessengerProvider).show(context, context.l10n.flashSaleSaved);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final products = [
      for (final product
          in ref.watch(sellerProductsProvider).value?.items ?? const <ProductModel>[])
        if (!product.hidden) product,
    ];
    final busy = ref.watch(flashSaleEditorProvider.select((state) => state.running));
    final language = Localizations.localeOf(context).toLanguageTag();
    return AlertDialog(
      title: Text(l10n.newFlashSale),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              if (products.isEmpty)
                Text(l10n.flashSaleNoProducts)
              else
                DropdownButtonFormField<String>(
                  initialValue: productId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.flashSaleProductLabel),
                  items: [
                    for (final product in products)
                      DropdownMenuItem(
                        value: product.id,
                        child: Text(product.name, overflow: .ellipsis),
                      ),
                  ],
                  validator: (value) => value == null ? l10n.flashSaleProductLabel : null,
                  onChanged: (value) => setState(() => productId = value),
                ),
              AppSpace.gapSm,
              TextFormField(
                controller: discount,
                keyboardType: .number,
                decoration: InputDecoration(labelText: l10n.flashSaleDiscountLabel),
                validator: (text) => rangeError(text, 5, 90),
              ),
              AppSpace.gapSm,
              TextFormField(
                controller: units,
                keyboardType: .number,
                decoration: InputDecoration(labelText: l10n.flashSaleUnitsLabel),
                validator: (text) => rangeError(text, 1, 10000),
              ),
              AppSpace.gapSm,
              TextFormField(
                controller: perCustomer,
                keyboardType: .number,
                decoration: InputDecoration(labelText: l10n.flashSalePerCustomerLabel),
                validator: (text) =>
                    rangeError(text, 1, (int.tryParse(units.text.trim()) ?? 10).clamped(1, 10)),
              ),
              AppSpace.gapMd,
              Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.xs,
                children: [
                  ChoiceChip(
                    label: Text(l10n.flashSaleStartNow),
                    selected: startsLater == null,
                    onSelected: (_) => setState(() => startsLater = null),
                  ),
                  ChoiceChip(
                    label: Text(switch (startsLater) {
                      final start? => l10n.flashSaleStartsAt(start.shortDateTime24(language)),
                      null => l10n.flashSaleStartLater,
                    }),
                    selected: startsLater != null,
                    onSelected: (_) => pickStart(),
                  ),
                ],
              ),
              AppSpace.gapSm,
              DropdownButtonFormField<Duration>(
                initialValue: duration,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.flashSaleDurationLabel),
                items: [
                  for (final option in FlashSaleFormDialog.durations)
                    DropdownMenuItem(
                      value: option,
                      child: Text(
                        option.inDays >= 1
                            ? l10n.flashSaleDays(option.inDays)
                            : l10n.flashSaleHours(option.inHours),
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value case final picked?) setState(() => duration = picked);
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          key: AppWidgetKeys.flashSaleSaveButton,
          onPressed: busy || products.isEmpty ? null : save,
          child: Text(l10n.scheduleFlashSale),
        ),
      ],
    );
  }
}
