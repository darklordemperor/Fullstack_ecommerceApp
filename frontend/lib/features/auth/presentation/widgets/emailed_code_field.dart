import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The field for a 6-digit code from an email. [error] is what the server
/// said about the last code; editing takes it away through [onEdited].
class EmailedCodeField extends StatelessWidget {
  const EmailedCodeField({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.error,
    required this.onEdited,
    this.onSubmitted,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String? error;
  final VoidCallback onEdited;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TextFormField(
      key: fieldKey,
      controller: controller,
      keyboardType: .number,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      onChanged: (_) => onEdited(),
      onFieldSubmitted: (_) => onSubmitted?.call(),
      forceErrorText: error,
      decoration: InputDecoration(
        labelText: l10n.codeLabel,
        errorMaxLines: 3,
        prefixIcon: const Icon(Icons.pin_outlined),
      ),
      validator: (value) => (value ?? '').length == 6 ? null : l10n.codeInvalid,
    );
  }
}
