import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// One line of the address form. [error] is what the server refused; editing
/// the field takes it away through [onEdited].
class AddressTextField extends StatelessWidget {
  const AddressTextField({
    super.key,
    required this.fieldKey,
    required this.error,
    required this.onEdited,
    required this.controller,
    required this.label,
    this.hint,
    this.autofill,
    this.keyboardType,
    this.inputFormatters = const [],
    this.validator,
    this.last = false,
  });

  final Key fieldKey;
  final String? error;
  final VoidCallback onEdited;
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? autofill;
  final TextInputType? keyboardType;
  final List<TextInputFormatter> inputFormatters;
  final FormFieldValidator<String>? validator;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.md),
    child: TextFormField(
      key: fieldKey,
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      textInputAction: last ? .done : .next,
      autofillHints: [?autofill],
      onChanged: (_) => onEdited(),
      forceErrorText: error,
      decoration: InputDecoration(labelText: label, hintText: hint, errorMaxLines: 3),
      validator: validator,
    ),
  );
}
