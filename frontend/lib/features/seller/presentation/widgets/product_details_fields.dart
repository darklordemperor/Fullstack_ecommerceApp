import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_details.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_specifications.dart';
import 'package:material_ui/material_ui.dart';

typedef SpecificationDraft = ({TextEditingController name, TextEditingController value});

/// What the product form holds of the specifications and the size table.
class ProductDetailsDraft {
  final rows = <SpecificationDraft>[];
  final sizes = TextEditingController();

  void fill(ProductModel product) {
    _clearRows();
    for (final item in product.specifications) {
      add(item.name, item.value);
    }
    sizes.text = product.sizeTable?.asText ?? '';
  }

  void add([String name = '', String value = '']) => rows.add((
    name: TextEditingController(text: name),
    value: TextEditingController(text: value),
  ));

  void removeAt(int index) => _dispose(rows.removeAt(index));

  /// Rows nobody filled in are left out; empty answers take the details off.
  Map<String, dynamic> toJson() => {
    'specifications': [
      for (final row in rows)
        if (row.name.text.trim().isNotEmpty)
          ProductSpecification(row.name.text.trim(), row.value.text.trim()).toJson(),
    ],
    'size_table': (SizeTableModel.tryParse(sizes.text) ?? const SizeTableModel()).toJson(),
  };

  void dispose() {
    _clearRows();
    sizes.dispose();
  }

  void _clearRows() {
    rows
      ..forEach(_dispose)
      ..clear();
  }

  static void _dispose(SpecificationDraft row) {
    row.name.dispose();
    row.value.dispose();
  }
}

/// Where a shop describes a product in facts and measurements.
class ProductDetailsFields extends StatefulWidget {
  const ProductDetailsFields({required this.draft, super.key});

  final ProductDetailsDraft draft;

  @override
  State<ProductDetailsFields> createState() => _ProductDetailsFieldsState();
}

class _ProductDetailsFieldsState extends State<ProductDetailsFields> {
  String? _checkName(SpecificationDraft row) {
    final l10n = context.l10n;
    final name = row.name.text.trim().toLowerCase();
    if (name.isEmpty) return row.value.text.trim().isEmpty ? null : l10n.specificationNameMissing;
    final same = widget.draft.rows.where((other) => other.name.text.trim().toLowerCase() == name);
    return same.length > 1 ? l10n.specificationNameTwice : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = widget.draft.rows;
    final titles = Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w700);
    final used = {for (final row in rows) row.name.text.trim().toLowerCase()};
    final more = rows.length < ProductSpecification.maxCount;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(l10n.specifications, style: titles),
        AppSpace.gapXs,
        Text(l10n.specificationsHelp),
        AppSpace.gapSm,
        for (final (index, row) in rows.indexed)
          Padding(
            key: ObjectKey(row.name),
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: Row(
              crossAxisAlignment: .start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: AppWidgetKeys.specificationName(index),
                    controller: row.name,
                    maxLength: ProductSpecification.maxNameLength,
                    decoration: InputDecoration(
                      labelText: l10n.specificationName,
                      counterText: '',
                      errorMaxLines: 3,
                    ),
                    validator: (_) => _checkName(row),
                  ),
                ),
                AppSpace.gapSm,
                Expanded(
                  child: TextFormField(
                    key: AppWidgetKeys.specificationValue(index),
                    controller: row.value,
                    maxLength: ProductSpecification.maxValueLength,
                    decoration: InputDecoration(
                      labelText: l10n.specificationValue,
                      counterText: '',
                      errorMaxLines: 3,
                    ),
                    validator: (value) =>
                        row.name.text.trim().isNotEmpty && (value ?? '').trim().isEmpty
                        ? l10n.specificationValueMissing
                        : null,
                  ),
                ),
                IconButton(
                  tooltip: l10n.specificationRemove,
                  onPressed: () => setState(() => widget.draft.removeAt(index)),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          children: [
            for (final name in l10n.specificationSuggestions.split(','))
              if (!used.contains(name.toLowerCase()))
                ActionChip(
                  label: Text(name),
                  onPressed: more ? () => setState(() => widget.draft.add(name)) : null,
                ),
            ActionChip(
              key: AppWidgetKeys.specificationAdd,
              avatar: const Icon(Icons.add_rounded),
              label: Text(l10n.specificationAdd),
              onPressed: more ? () => setState(widget.draft.add) : null,
            ),
          ],
        ),
        AppSpace.gapLg,
        Text(l10n.sizeTable, style: titles),
        AppSpace.gapXs,
        Text(l10n.sizeTableHelp),
        AppSpace.gapSm,
        TextFormField(
          key: AppWidgetKeys.sizeTableText,
          controller: widget.draft.sizes,
          minLines: 3,
          maxLines: 8,
          decoration: InputDecoration(hintText: l10n.sizeTableHint, errorMaxLines: 4),
          validator: (text) =>
              (text ?? '').trim().isEmpty || SizeTableModel.tryParse(text ?? '') != null
              ? null
              : l10n.sizeTableInvalid,
        ),
        ValueListenableBuilder(
          valueListenable: widget.draft.sizes,
          builder: (context, value, _) => switch (SizeTableModel.tryParse(value.text)) {
            final table? => Padding(
              padding: const EdgeInsets.only(top: AppSpace.sm),
              child: SizeTableView(table: table),
            ),
            null => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }
}
