import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:material_ui/material_ui.dart';

/// The note a customer left for the shop with an order.
class CustomerNoteTile extends StatelessWidget {
  const CustomerNoteTile({super.key, required this.note});

  final String note;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.edit_note_rounded),
    title: Text(context.l10n.orderCustomerNote),
    subtitle: Text(note),
  );
}
