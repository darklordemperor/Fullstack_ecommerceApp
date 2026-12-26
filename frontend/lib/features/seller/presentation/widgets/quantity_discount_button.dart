import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/quantity_discount.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a product's discount for buying several units and opens the dialog
/// that changes it.
class QuantityDiscountButton extends ConsumerWidget {
  const QuantityDiscountButton({super.key, required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final idle = ref.watch(
      sellerProductMutationProvider.select((state) => state.operation == null),
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: AppWidgetKeys.quantityDiscountButton(product.id),
        style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
        icon: const Icon(Icons.sell_outlined, size: 18),
        label: Text(switch (product.quantityDiscount) {
          final discount? => l10n.quantityDiscountAt(
            discount.minQuantity,
            discount.discountPercent,
          ),
          null => l10n.quantityDiscountAdd,
        }),
        onPressed: idle ? () => _edit(context, ref) : null,
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final change = await showDialog<QuantityDiscountChange>(
      context: context,
      routeSettings: const RouteSettings(name: 'quantity-discount'),
      builder: (_) =>
          QuantityDiscountDialog(productName: product.name, discount: product.quantityDiscount),
    );
    if (change == null || !context.mounted) return;
    final saved = await ref
        .read(sellerProductMutationProvider.notifier)
        .setQuantityDiscount(product.id, change.discount);
    if (!saved || !context.mounted) return;
    ref.read(appMessengerProvider).show(context, context.l10n.quantityDiscountSaved);
  }
}

/// What the dialog was closed with; a null [discount] removes it.
final class QuantityDiscountChange {
  const QuantityDiscountChange(this.discount);

  final QuantityDiscount? discount;
}

class QuantityDiscountDialog extends StatefulWidget {
  const QuantityDiscountDialog({super.key, required this.productName, this.discount});

  final String productName;
  final QuantityDiscount? discount;

  @override
  State<QuantityDiscountDialog> createState() => _QuantityDiscountDialogState();
}

class _QuantityDiscountDialogState extends State<QuantityDiscountDialog> {
  late final TextEditingController _units = .new(text: '${widget.discount?.minQuantity ?? 3}');
  late final TextEditingController _percent = .new(
    text: '${widget.discount?.discountPercent ?? 10}',
  );
  bool _unitsInvalid = false;
  bool _percentInvalid = false;

  @override
  void dispose() {
    _units.dispose();
    _percent.dispose();
    super.dispose();
  }

  void _save() {
    final units = int.tryParse(_units.text) ?? 0;
    final percent = int.tryParse(_percent.text) ?? 0;
    final unitsInvalid = units < 2 || units > 100;
    final percentInvalid = percent < 1 || percent > 90;
    if (unitsInvalid || percentInvalid) {
      setState(() {
        _unitsInvalid = unitsInvalid;
        _percentInvalid = percentInvalid;
      });
      return;
    }
    Navigator.pop(
      context,
      QuantityDiscountChange(QuantityDiscount(minQuantity: units, discountPercent: percent)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)];
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.quantityDiscountTitle),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        children: [
          Text(l10n.quantityDiscountHelp(widget.productName)),
          AppSpace.gapMd,
          TextField(
            key: AppWidgetKeys.quantityDiscountUnits,
            controller: _units,
            keyboardType: .number,
            inputFormatters: digits,
            decoration: InputDecoration(
              labelText: l10n.quantityDiscountUnits,
              errorText: _unitsInvalid ? l10n.quantityDiscountUnitsInvalid : null,
            ),
          ),
          AppSpace.gapSm,
          TextField(
            key: AppWidgetKeys.quantityDiscountPercent,
            controller: _percent,
            keyboardType: .number,
            inputFormatters: digits,
            decoration: InputDecoration(
              labelText: l10n.quantityDiscountPercent,
              errorText: _percentInvalid ? l10n.quantityDiscountPercentInvalid : null,
            ),
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        if (widget.discount != null)
          TextButton(
            onPressed: () => Navigator.pop(context, const QuantityDiscountChange(null)),
            child: Text(l10n.quantityDiscountOff),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.quantityDiscountSave,
          onPressed: _save,
          child: Text(l10n.stockAlertSave),
        ),
      ],
    );
  }
}
