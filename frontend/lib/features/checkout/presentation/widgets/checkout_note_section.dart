import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/checkout/domain/entities/order_note.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/checkout_notes_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// An optional note to every shop of the checkout, names by seller id.
class CheckoutNoteSection extends ConsumerWidget {
  const CheckoutNoteSection({super.key, required this.shops});

  final Map<String, String> shops;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: AppSpace.md,
          children: [
            Text(
              context.l10n.checkoutNoteTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w900),
            ),
            for (final MapEntry(key: sellerId, value: name) in shops.entries)
              TextFormField(
                key: AppWidgetKeys.checkoutNote(sellerId),
                initialValue: ref.watch(checkoutNotesProvider.select((notes) => notes[sellerId])),
                maxLength: OrderNote.maxLength,
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: name.isEmpty ? context.l10n.seller : name,
                  hintText: context.l10n.checkoutNoteHint,
                  prefixIcon: const Icon(Icons.edit_note_rounded),
                ),
                onChanged: (note) => ref.read(checkoutNotesProvider.notifier).write(sellerId, note),
              ),
          ],
        ),
      ),
    );
  }
}
