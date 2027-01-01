import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_details.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:material_ui/material_ui.dart';

/// A product's facts and size table; nothing for a product without them.
class ProductSpecificationsPanel extends StatelessWidget {
  const ProductSpecificationsPanel({required this.product, super.key});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final title = theme.textTheme.titleMedium?.copyWith(fontWeight: .w900);
    final table = product.sizeTable;
    if (product.specifications.isEmpty && table == null) return const SizedBox.shrink();
    return AppInfoPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          if (product.specifications.isNotEmpty) ...[
            Text(l10n.specifications, style: title),
            AppSpace.gapSm,
            for (final item in product.specifications)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
                child: Row(
                  crossAxisAlignment: .start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        item.name,
                        style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                    AppSpace.gapSm,
                    Expanded(
                      flex: 3,
                      child: Text(item.value, style: const TextStyle(fontWeight: .w700)),
                    ),
                  ],
                ),
              ),
          ],
          if (product.specifications.isNotEmpty && table != null) AppSpace.gapLg,
          if (table != null) ...[
            Text(l10n.sizeTable, style: title),
            AppSpace.gapSm,
            SizeTableView(table: table),
          ],
        ],
      ),
    );
  }
}

/// A size table that scrolls sideways when it is wider than the screen.
class SizeTableView extends StatelessWidget {
  const SizeTableView({required this.table, super.key});

  final SizeTableModel table;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    TableRow line(List<String> cells, {bool titles = false}) => TableRow(
      decoration: titles ? BoxDecoration(color: colors.surfaceContainerHighest) : null,
      children: [
        for (final (index, cell) in cells.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.sm),
            child: Text(
              cell.isEmpty ? '–' : cell,
              style: titles || index == 0 ? const TextStyle(fontWeight: .w700) : null,
            ),
          ),
      ],
    );
    return SingleChildScrollView(
      scrollDirection: .horizontal,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: .all(color: colors.outlineVariant),
        children: [line(table.columns, titles: true), for (final row in table.rows) line(row)],
      ),
    );
  }
}
