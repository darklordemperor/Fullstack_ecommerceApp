import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_photo_widgets.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

String returnKindLabel(AppLocalizations l10n, ReturnKind kind) => switch (kind) {
  .refund => l10n.returnKindRefund,
  .exchange => l10n.returnKindExchange,
};

String returnReasonLabel(AppLocalizations l10n, ReturnReason reason) => switch (reason) {
  .damaged => l10n.returnReasonDamaged,
  .wrongItem => l10n.returnReasonWrongItem,
  .notAsDescribed => l10n.returnReasonNotAsDescribed,
  .changedMind => l10n.returnReasonChangedMind,
  .other => l10n.returnReasonOther,
};

String returnStatusLabel(AppLocalizations l10n, ReturnStatus status) => switch (status) {
  .requested => l10n.returnStatusRequested,
  .approved => l10n.returnStatusApproved,
  .rejected => l10n.returnStatusRejected,
  .cancelled => l10n.returnStatusCancelled,
  .shippedBack => l10n.returnStatusShippedBack,
  .received => l10n.returnStatusReceived,
  .refundRequested => l10n.returnStatusRefundRequested,
  .replacementShipped => l10n.returnStatusReplacementShipped,
};

/// Asks for refund or exchange, a reason and a note. Pops a [ReturnDraft],
/// or null when cancelled.
class ReturnRequestDialog extends ConsumerStatefulWidget {
  const ReturnRequestDialog({super.key, required this.orderId});

  /// The order whose lines can be picked; every unit is picked at first.
  final String orderId;

  static Future<ReturnDraft?> show(BuildContext context, String orderId) => showDialog<ReturnDraft>(
    context: context,
    routeSettings: const RouteSettings(name: 'request-order-return'),
    builder: (_) => ReturnRequestDialog(orderId: orderId),
  );

  @override
  ConsumerState<ReturnRequestDialog> createState() => _ReturnRequestDialogState();
}

class _ReturnRequestDialogState extends ConsumerState<ReturnRequestDialog> {
  final formKey = GlobalKey<FormState>();
  final note = TextEditingController();
  ReturnKind kind = .refund;
  ReturnReason reason = .damaged;

  /// Units picked per line index; a line not here keeps all its units.
  final Map<int, int> picked = {};
  bool noneChosen = false;

  int _units(int index, OrderItemModel line) => picked[index] ?? line.quantity;

  /// The picked lines, or none when every unit is picked (the whole order).
  List<ReturnItemChoice> _choices(List<OrderItemModel> lines) {
    if ([for (final (index, line) in lines.indexed) _units(index, line) == line.quantity]
        .every((full) => full)) {
      return const [];
    }
    return [
      for (final (index, line) in lines.indexed)
        if (_units(index, line) > 0)
          ReturnItemChoice(
            productId: line.productId,
            variantId: line.variantId,
            quantity: _units(index, line),
          ),
    ];
  }

  void _setUnits(int index, int value) => setState(() {
    picked[index] = value;
    noneChosen = false;
  });

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lines = ref.watch(
      customerOrderProvider(widget.orderId).select((order) => order.value?.items ?? const []),
    );
    return AlertDialog(
      title: Text(l10n.returnRequestTitle),
      scrollable: true,
      content: SizedBox(
        width: 480,
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Text(l10n.returnWholeOrderHint),
              for (final (index, line) in lines.indexed)
                ReturnLinePicker(
                  index: index,
                  name: line.variantName.isEmpty ? line.name : '${line.name} (${line.variantName})',
                  bought: line.quantity,
                  units: _units(index, line),
                  onChanged: (value) => _setUnits(index, value),
                ),
              if (noneChosen)
                Text(
                  l10n.returnChooseItems,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              AppSpace.gapSm,
              SegmentedButton<ReturnKind>(
                segments: [
                  for (final option in ReturnKind.values)
                    ButtonSegment(value: option, label: Text(returnKindLabel(l10n, option))),
                ],
                selected: {kind},
                onSelectionChanged: (selection) =>
                    setState(() => kind = selection.firstOrNull ?? kind),
              ),
              AppSpace.gapSm,
              DropdownButtonFormField<ReturnReason>(
                key: AppWidgetKeys.returnReasonField,
                isExpanded: true,
                initialValue: reason,
                decoration: InputDecoration(labelText: l10n.returnReasonLabel),
                items: [
                  for (final option in ReturnReason.values)
                    DropdownMenuItem(value: option, child: Text(returnReasonLabel(l10n, option))),
                ],
                onChanged: (value) => setState(() => reason = value ?? reason),
              ),
              AppSpace.gapSm,
              TextFormField(
                key: AppWidgetKeys.returnNoteField,
                controller: note,
                minLines: 2,
                maxLines: 4,
                maxLength: ReturnLimits.noteMaxLength,
                decoration: InputDecoration(labelText: l10n.returnNoteLabel),
                validator: (value) =>
                    ReturnDraft(kind: kind, reason: reason, note: value ?? '').valid
                    ? null
                    : l10n.returnNoteRequired,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.returnSubmit,
          onPressed: () {
            if (formKey.currentState?.validate() != true) return;
            final nothingPicked = [for (final (index, line) in lines.indexed) _units(index, line)]
                .every((count) => count == 0);
            if (lines.isNotEmpty && nothingPicked) {
              setState(() => noneChosen = true);
              return;
            }
            Navigator.of(
              context,
            ).pop(ReturnDraft(kind: kind, reason: reason, note: note.text, items: _choices(lines)));
          },
          child: Text(l10n.returnSubmit),
        ),
      ],
    );
  }
}

/// One order line in the return dialog: a checkbox for the line and, when
/// more than one unit was bought, fewer/more buttons for how many.
class ReturnLinePicker extends StatelessWidget {
  const ReturnLinePicker({
    super.key,
    required this.index,
    required this.name,
    required this.bought,
    required this.units,
    required this.onChanged,
  });

  final int index;
  final String name;

  /// Units of the line in the order; [units] of them are picked.
  final int bought;
  final int units;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        CheckboxListTile(
          key: AppWidgetKeys.returnLine(index),
          contentPadding: .zero,
          controlAffinity: .leading,
          value: units > 0,
          title: Text(name),
          onChanged: (checked) => onChanged(checked == true ? bought : 0),
        ),
        if (bought > 1 && units > 0)
          Row(
            children: [
              IconButton(
                key: AppWidgetKeys.returnLineFewer(index),
                tooltip: l10n.returnFewer,
                onPressed: units > 1 ? () => onChanged(units - 1) : null,
                icon: const Icon(Icons.remove_rounded),
              ),
              Text(l10n.returnUnitsOf(units, bought)),
              IconButton(
                key: AppWidgetKeys.returnLineMore(index),
                tooltip: l10n.returnMore,
                onPressed: units < bought ? () => onChanged(units + 1) : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
      ],
    );
  }
}

/// Asks for a carrier and tracking number. Pops a [ReturnParcel], or null.
class ReturnParcelDialog extends StatefulWidget {
  const ReturnParcelDialog({super.key, required this.title});

  final String title;

  static Future<ReturnParcel?> show(BuildContext context, String title) => showDialog<ReturnParcel>(
    context: context,
    routeSettings: const RouteSettings(name: 'return-parcel'),
    builder: (_) => ReturnParcelDialog(title: title),
  );

  @override
  State<ReturnParcelDialog> createState() => _ReturnParcelDialogState();
}

class _ReturnParcelDialogState extends State<ReturnParcelDialog> {
  final formKey = GlobalKey<FormState>();
  final carrier = TextEditingController();
  final tracking = TextEditingController();

  @override
  void dispose() {
    carrier.dispose();
    tracking.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String? required(String? value) =>
        (value ?? '').trim().isEmpty ? l10n.returnTrackingRequired : null;
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: .min,
          children: [
            TextFormField(
              key: AppWidgetKeys.returnCarrierField,
              controller: carrier,
              maxLength: ReturnLimits.trackingMaxLength,
              decoration: InputDecoration(labelText: l10n.returnCarrierLabel, counterText: ''),
              validator: required,
            ),
            AppSpace.gapSm,
            TextFormField(
              key: AppWidgetKeys.returnTrackingField,
              controller: tracking,
              maxLength: ReturnLimits.trackingMaxLength,
              decoration: InputDecoration(labelText: l10n.returnTrackingLabel, counterText: ''),
              validator: required,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.returnDialogSubmit,
          onPressed: () {
            if (formKey.currentState?.validate() != true) return;
            Navigator.of(context)
                .pop(ReturnParcel(carrier: carrier.text.trim(), tracking: tracking.text.trim()));
          },
          child: Text(l10n.returnSaveParcel),
        ),
      ],
    );
  }
}

/// Asks the shop for return instructions ([minLength] 0) or a rejection
/// reason ([minLength] 10). Pops the note, or null.
class ReturnNoteDialog extends StatefulWidget {
  const ReturnNoteDialog({
    super.key,
    required this.title,
    required this.label,
    required this.confirm,
    required this.minLength,
  });

  final String title;
  final String label;
  final String confirm;
  final int minLength;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required String label,
    required String confirm,
    int minLength = 0,
  }) => showDialog<String>(
    context: context,
    routeSettings: const RouteSettings(name: 'return-note'),
    builder: (_) =>
        ReturnNoteDialog(title: title, label: label, confirm: confirm, minLength: minLength),
  );

  @override
  State<ReturnNoteDialog> createState() => _ReturnNoteDialogState();
}

class _ReturnNoteDialogState extends State<ReturnNoteDialog> {
  final formKey = GlobalKey<FormState>();
  final note = TextEditingController();

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Form(
        key: formKey,
        child: TextFormField(
          key: AppWidgetKeys.returnSellerNoteField,
          controller: note,
          minLines: 2,
          maxLines: 4,
          maxLength: ReturnLimits.noteMaxLength,
          decoration: InputDecoration(labelText: widget.label),
          validator: (value) => (value ?? '').trim().runes.length < widget.minLength
              ? l10n.returnRejectNoteRequired
              : null,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.returnDialogSubmit,
          onPressed: () {
            if (formKey.currentState?.validate() != true) return;
            Navigator.of(context).pop(note.text.trim());
          },
          child: Text(widget.confirm),
        ),
      ],
    );
  }
}

/// One return: the order, what was asked and why, where it stands, the
/// notes and parcels, and the step the viewer can take.
class ReturnCard extends StatelessWidget {
  const ReturnCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.open,
    required this.details,
    required this.actions,
    this.photos = const [],
  });

  final String title;

  /// What was asked and why.
  final String subtitle;
  final String status;
  final bool open;

  /// Notes and parcels, one line each.
  final List<String> details;
  final List<Widget> actions;

  /// What is wrong, as the customer photographed it.
  final List<ReviewPhotoModel> photos;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(title, style: text.titleSmall?.copyWith(fontWeight: .w900)),
            AppSpace.gapXs,
            Text(subtitle),
            AppSpace.gapXs,
            // An outlined pill that grows with its text: a Chip keeps one
            // line, which cut long Thai statuses at large text sizes.
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: AppRadius.brPill,
                border: Border.fromBorderSide(BorderSide(color: colors.outlineVariant)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.xs),
                child: Row(
                  mainAxisSize: .min,
                  children: [
                    Icon(
                      open ? Icons.hourglass_top_rounded : Icons.check_circle_outline_rounded,
                      size: AppIconSize.sm,
                      color: open ? colors.primary : colors.onSurfaceVariant,
                    ),
                    AppSpace.gapXs,
                    Flexible(
                      child: Text(status, style: text.labelLarge?.copyWith(fontWeight: .w700)),
                    ),
                  ],
                ),
              ),
            ),
            for (final line in details) ...[
              AppSpace.gapXs,
              Text(line, style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
            ],
            if (photos.isNotEmpty) ...[
              AppSpace.gapSm,
              ReviewPhotoStrip(
                photoUrls: [for (final photo in photos) photo.url],
                thumbnailUrls: [for (final photo in photos) photo.thumbnailUrl],
              ),
            ],
            if (actions.isNotEmpty) ...[
              AppSpace.gapSm,
              Wrap(spacing: AppSpace.sm, runSpacing: AppSpace.sm, children: actions),
            ],
          ],
        ),
      ),
    );
  }
}
