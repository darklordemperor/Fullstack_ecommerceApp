import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/stock_alert_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a product's low-stock limit and opens the dialog that changes it.
/// Hidden while the limits cannot be read.
class StockAlertButton extends ConsumerWidget {
  const StockAlertButton({super.key, required this.productId, required this.productName});

  final String productId;
  final String productName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final limits = ref.watch(stockAlertsProvider.select((state) => state.value));
    if (limits == null) return const SizedBox.shrink();
    final limit = limits[productId];
    final l10n = context.l10n;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: AppWidgetKeys.stockAlertButton(productId),
        style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
        icon: Icon(
          limit == null ? Icons.notification_add_outlined : Icons.notifications_active_outlined,
          size: 18,
        ),
        label: Text(limit == null ? l10n.stockAlertAdd : l10n.stockAlertAt(limit)),
        onPressed: () => _edit(context, ref, limit),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, int? limit) async {
    final change = await showDialog<StockAlertChange>(
      context: context,
      routeSettings: const RouteSettings(name: 'stock-alert'),
      builder: (_) => StockAlertDialog(productName: productName, limit: limit),
    );
    if (change == null || !context.mounted) return;
    final error = await ref.read(stockAlertsProvider.notifier).save(productId, change.limit);
    if (!context.mounted) return;
    final l10n = context.l10n;
    ref
        .read(appMessengerProvider)
        .show(context, error == null ? l10n.stockAlertSaved : friendlyError(error, l10n));
  }
}

/// What the dialog was closed with; a null [limit] switches the alert off.
final class StockAlertChange {
  const StockAlertChange(this.limit);

  final int? limit;
}

class StockAlertDialog extends StatefulWidget {
  const StockAlertDialog({super.key, required this.productName, this.limit});

  final String productName;
  final int? limit;

  @override
  State<StockAlertDialog> createState() => _StockAlertDialogState();
}

class _StockAlertDialogState extends State<StockAlertDialog> {
  static const _maxLimit = 9999;
  late final TextEditingController _controller = .new(text: '${widget.limit ?? 5}');
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final limit = int.tryParse(_controller.text);
    if (limit == null || limit < 1 || limit > _maxLimit) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, StockAlertChange(limit));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.stockAlertTitle),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        children: [
          Text(l10n.stockAlertHelp(widget.productName)),
          const SizedBox(height: 16),
          TextField(
            key: AppWidgetKeys.stockAlertField,
            controller: _controller,
            autofocus: true,
            keyboardType: .number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            decoration: InputDecoration(
              labelText: l10n.stockAlertLimit,
              errorText: _invalid ? l10n.stockAlertInvalid : null,
            ),
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        if (widget.limit != null)
          TextButton(
            onPressed: () => Navigator.pop(context, const StockAlertChange(null)),
            child: Text(l10n.stockAlertOff),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.stockAlertSave,
          onPressed: _save,
          child: Text(l10n.stockAlertSave),
        ),
      ],
    );
  }
}
