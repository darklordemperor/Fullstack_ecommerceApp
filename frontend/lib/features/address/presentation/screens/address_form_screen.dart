import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/network/http_status_codes.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/address/domain/entities/address_model.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce_frontend/features/address/presentation/widgets/address_text_field.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Creates an address, or edits the entry with [addressId]. Field rules mirror
/// the API; server field errors are shown on their fields until edited.
class AddressFormScreen extends ConsumerStatefulWidget {
  const AddressFormScreen({super.key, this.addressId});

  final String? addressId;

  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends ConsumerState<AddressFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _recipient = TextEditingController();
  final _phone = TextEditingController();
  final _line1 = TextEditingController();
  final _line2 = TextEditingController();
  final _subdistrict = TextEditingController();
  final _district = TextEditingController();
  final _province = TextEditingController();
  final _postalCode = TextEditingController();
  bool _makeDefault = false;
  bool _wasDefault = false;
  bool _prefilled = false;
  bool _saving = false;

  /// API field name -> true while the server's error for it is shown.
  final Set<String> _serverErrors = {};

  bool get _editing => widget.addressId != null;

  @override
  void dispose() {
    _recipient.dispose();
    _phone.dispose();
    _line1.dispose();
    _line2.dispose();
    _subdistrict.dispose();
    _district.dispose();
    _province.dispose();
    _postalCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final book = ref.watch(addressBookProvider);
    final existing = _editing ? ref.watch(addressByIdProvider(widget.addressId!)) : null;
    if (existing != null && !_prefilled) _prefill(existing);

    final Widget body;
    if (_editing && existing == null) {
      body = book.isLoading
          ? const Center(child: CircularProgressIndicator())
          : AppErrorState(
              message: book.hasError ? friendlyError(book.error!, l10n) : l10n.addressEmptyTitle,
              onRetry: () => ref.invalidate(addressBookProvider),
            );
    } else {
      String? required(String? value) =>
          value == null || value.trim().isEmpty ? l10n.addressRequiredError : null;
      body = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              child: ListView(
                padding: const EdgeInsets.all(AppSpace.lg),
                children: [
                  AddressTextField(
                    fieldKey: AppWidgetKeys.addressRecipientField,
                    error: _serverMessage('recipient_name'),
                    onEdited: () => _clearServerError('recipient_name'),
                    controller: _recipient,
                    label: l10n.addressRecipientLabel,
                    autofill: AutofillHints.name,
                    validator: required,
                  ),
                  AddressTextField(
                    fieldKey: AppWidgetKeys.addressPhoneField,
                    error: _serverMessage('phone'),
                    onEdited: () => _clearServerError('phone'),
                    controller: _phone,
                    label: l10n.addressPhoneLabel,
                    hint: l10n.addressPhoneHint,
                    autofill: AutofillHints.telephoneNumber,
                    keyboardType: .phone,
                    validator: (value) =>
                        AddressRules.isValidPhone(value ?? '') ? null : l10n.addressPhoneError,
                  ),
                  AddressTextField(
                    fieldKey: AppWidgetKeys.addressLine1Field,
                    error: _serverMessage('line1'),
                    onEdited: () => _clearServerError('line1'),
                    controller: _line1,
                    label: l10n.addressLine1Label,
                    autofill: AutofillHints.streetAddressLine1,
                    validator: required,
                  ),
                  AddressTextField(
                    fieldKey: AppWidgetKeys.addressLine2Field,
                    error: _serverMessage('line2'),
                    onEdited: () => _clearServerError('line2'),
                    controller: _line2,
                    label: l10n.addressLine2Label,
                    autofill: AutofillHints.streetAddressLine2,
                  ),
                  AddressTextField(
                    fieldKey: AppWidgetKeys.addressSubdistrictField,
                    error: _serverMessage('subdistrict'),
                    onEdited: () => _clearServerError('subdistrict'),
                    controller: _subdistrict,
                    label: l10n.addressSubdistrictLabel,
                    autofill: AutofillHints.sublocality,
                    validator: required,
                  ),
                  AddressTextField(
                    fieldKey: AppWidgetKeys.addressDistrictField,
                    error: _serverMessage('district'),
                    onEdited: () => _clearServerError('district'),
                    controller: _district,
                    label: l10n.addressDistrictLabel,
                    autofill: AutofillHints.addressCity,
                    validator: required,
                  ),
                  AddressTextField(
                    fieldKey: AppWidgetKeys.addressProvinceField,
                    error: _serverMessage('province'),
                    onEdited: () => _clearServerError('province'),
                    controller: _province,
                    label: l10n.addressProvinceLabel,
                    autofill: AutofillHints.addressState,
                    validator: required,
                  ),
                  AddressTextField(
                    fieldKey: AppWidgetKeys.addressPostalCodeField,
                    error: _serverMessage('postal_code'),
                    onEdited: () => _clearServerError('postal_code'),
                    controller: _postalCode,
                    label: l10n.addressPostalCodeLabel,
                    autofill: AutofillHints.postalCode,
                    keyboardType: .number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(5),
                    ],
                    validator: (value) => AddressRules.isValidPostalCode(value ?? '')
                        ? null
                        : l10n.addressPostalCodeError,
                    last: true,
                  ),
                  SwitchListTile(
                    key: AppWidgetKeys.addressDefaultSwitch,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.addressMakeDefaultLabel),
                    value: _makeDefault,
                    // The current default stays default until another is chosen.
                    onChanged: _wasDefault ? null : (value) => setState(() => _makeDefault = value),
                  ),
                  AppSpace.gapLg,
                  FilledButton(
                    key: AppWidgetKeys.addressSaveButton,
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.addressSave),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(_editing ? l10n.addressEditTitle : l10n.addressNewTitle),
      ),
      body: SafeArea(child: body),
    );
  }

  void _clearServerError(String apiField) {
    if (_serverErrors.contains(apiField)) setState(() => _serverErrors.remove(apiField));
  }

  /// What the server refused about a field; null when nothing.
  String? _serverMessage(String apiField) {
    if (!_serverErrors.contains(apiField)) return null;
    final l10n = context.l10n;
    return switch (apiField) {
      'phone' => l10n.addressPhoneError,
      'postal_code' => l10n.addressPostalCodeError,
      _ => l10n.addressRequiredError,
    };
  }

  void _prefill(AddressModel address) {
    _prefilled = true;
    _recipient.text = address.recipientName;
    _phone.text = address.phone;
    _line1.text = address.line1;
    _line2.text = address.line2;
    _subdistrict.text = address.subdistrict;
    _district.text = address.district;
    _province.text = address.province;
    _postalCode.text = address.postalCode;
    _makeDefault = address.isDefault;
    _wasDefault = address.isDefault;
  }

  Future<void> _save() async {
    if (_saving) return;
    final valid = _formKey.currentState?.validate() ?? false;
    setState(() {
      _serverErrors.clear();
      _saving = valid;
    });
    if (!valid) return;

    final context = this.context;
    final draft = AddressDraft(
      recipientName: _recipient.text,
      phone: _phone.text,
      line1: _line1.text,
      line2: _line2.text,
      subdistrict: _subdistrict.text,
      district: _district.text,
      province: _province.text,
      postalCode: _postalCode.text,
      isDefault: _makeDefault,
    );
    try {
      if (_editing) {
        await ref.read(addressBookProvider.notifier).save(widget.addressId!, draft);
      } else {
        await ref.read(addressBookProvider.notifier).create(draft);
      }
      if (!context.mounted) return;
      ref.read(appMessengerProvider).show(context, context.l10n.addressSaved);
      if (context.canPop()) {
        context.pop();
      } else {
        const AddressBookRoute().go(context);
      }
    } on DioException catch (error) {
      if (!context.mounted) return;
      if (!_applyServerErrors(error)) {
        final full =
            error.response?.statusCode == HttpStatusCodes.conflict &&
            '${error.response?.data}'.contains('address book is full');
        ref
            .read(appMessengerProvider)
            .show(
              context,
              full ? context.l10n.addressBookFull : friendlyError(error, context.l10n),
            );
      }
    } on Exception catch (error) {
      if (context.mounted) {
        ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
      }
    } finally {
      if (context.mounted) setState(() => _saving = false);
    }
  }

  bool _applyServerErrors(DioException error) {
    final data = error.response?.data;
    if (error.response?.statusCode != HttpStatusCodes.badRequest || data is! Map) return false;
    final fields = data['error'];
    if (fields is! Map || fields.isEmpty) return false;
    setState(() => _serverErrors.addAll(fields.keys.map((key) => '$key')));
    return true;
  }
}
