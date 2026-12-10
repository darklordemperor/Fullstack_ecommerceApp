import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/returns/domain/entities/return_models.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

String returnKindLabel(AppLocalizations l10n, ReturnKind kind) => switch (kind) {
  ReturnKind.refund => l10n.returnKindRefund,
  ReturnKind.exchange => l10n.returnKindExchange,
};

String returnReasonLabel(AppLocalizations l10n, ReturnReason reason) => switch (reason) {
  ReturnReason.damaged => l10n.returnReasonDamaged,
  ReturnReason.wrongItem => l10n.returnReasonWrongItem,
  ReturnReason.notAsDescribed => l10n.returnReasonNotAsDescribed,
  ReturnReason.changedMind => l10n.returnReasonChangedMind,
  ReturnReason.other => l10n.returnReasonOther,
};

String returnStatusLabel(AppLocalizations l10n, ReturnStatus status) => switch (status) {
  ReturnStatus.requested => l10n.returnStatusRequested,
  ReturnStatus.approved => l10n.returnStatusApproved,
  ReturnStatus.rejected => l10n.returnStatusRejected,
  ReturnStatus.cancelled => l10n.returnStatusCancelled,
  ReturnStatus.shippedBack => l10n.returnStatusShippedBack,
  ReturnStatus.received => l10n.returnStatusReceived,
  ReturnStatus.refundRequested => l10n.returnStatusRefundRequested,
  ReturnStatus.replacementShipped => l10n.returnStatusReplacementShipped,
};

/// Asks for refund or exchange, a reason and a note. Pops a [ReturnDraft],
/// or null when cancelled.
class ReturnRequestDialog extends StatefulWidget {
  const ReturnRequestDialog({super.key});

  static Future<ReturnDraft?> show(BuildContext context) => showDialog<ReturnDraft>(
    context: context,
    routeSettings: const RouteSettings(name: 'request-order-return'),
    builder: (_) => const ReturnRequestDialog(),
  );

  @override
  State<ReturnRequestDialog> createState() => _ReturnRequestDialogState();
}

class _ReturnRequestDialogState extends State<ReturnRequestDialog> {
  final formKey = GlobalKey<FormState>();
  final note = TextEditingController();
  ReturnKind kind = ReturnKind.refund;
  ReturnReason reason = ReturnReason.damaged;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.returnRequestTitle),
      scrollable: true,
      content: SizedBox(
        width: 480,
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.returnWholeOrderHint),
              AppSpace.gapSm,
              SegmentedButton<ReturnKind>(
                segments: [
                  for (final option in ReturnKind.values)
                    ButtonSegment(value: option, label: Text(returnKindLabel(l10n, option))),
                ],
                selected: {kind},
                onSelectionChanged: (selection) => setState(() => kind = selection.first),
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
            Navigator.of(context).pop(ReturnDraft(kind: kind, reason: reason, note: note.text));
          },
          child: Text(l10n.returnSubmit),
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
          mainAxisSize: MainAxisSize.min,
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
  });

  final String title;

  /// What was asked and why.
  final String subtitle;
  final String status;
  final bool open;

  /// Notes and parcels, one line each.
  final List<String> details;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w900)),
            AppSpace.gapXs,
            Text(subtitle),
            AppSpace.gapXs,
            Chip(
              avatar: Icon(
                open ? Icons.hourglass_top_rounded : Icons.check_circle_outline_rounded,
                size: AppIconSize.sm,
                color: open ? colors.primary : colors.onSurfaceVariant,
              ),
              label: Text(status),
            ),
            for (final line in details) ...[
              AppSpace.gapXs,
              Text(line, style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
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
