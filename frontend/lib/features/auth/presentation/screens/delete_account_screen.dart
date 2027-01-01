import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/theme_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/change_password_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Explains what deletion removes and keeps, then deletes the customer
/// account after the password and an explicit confirmation. On success the
/// session ends and the router sends the user to sign-in with a message.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _confirmed = false;
  bool _obscure = true;
  bool _busy = false;
  String? _passwordError;

  /// Why the API refused, shown above the form until the next attempt.
  String? _refusal;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.deleteAccountTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.lg),
                child: Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    Row(
                      crossAxisAlignment: .start,
                      children: [
                        Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error),
                        AppSpace.gapSm,
                        Expanded(
                          child: Text(
                            l10n.deleteAccountIntro,
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: .w800),
                          ),
                        ),
                      ],
                    ),
                    AppSpace.gapMd,
                    Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        for (final line in [
                          l10n.deleteAccountErased,
                          l10n.deleteAccountKept,
                          l10n.deleteAccountBlockers,
                        ]) ...[Text('• $line'), AppSpace.gapSm],
                      ],
                    ),
                    if (_refusal != null) ...[
                      AppSpace.gapSm,
                      Text(_refusal!, style: TextStyle(color: theme.colorScheme.error)),
                    ],
                    AppSpace.gapLg,
                    TextFormField(
                      key: AppWidgetKeys.deleteAccountPasswordField,
                      controller: _password,
                      obscureText: _obscure,
                      autofillHints: const [AutofillHints.password],
                      onChanged: (_) {
                        if (_passwordError != null) setState(() => _passwordError = null);
                      },
                      forceErrorText: _passwordError,
                      decoration: InputDecoration(
                        labelText: l10n.deleteAccountPasswordLabel,
                        errorMaxLines: 3,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: PasswordVisibilityToggle(
                          obscured: _obscure,
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (value) =>
                          (value ?? '').isEmpty ? l10n.currentPasswordRequired : null,
                    ),
                    AppSpace.gapSm,
                    CheckboxListTile(
                      key: AppWidgetKeys.deleteAccountConfirmCheckbox,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: .leading,
                      value: _confirmed,
                      onChanged: (value) => setState(() => _confirmed = value ?? false),
                      title: Text(l10n.deleteAccountConfirm),
                    ),
                    AppSpace.gapLg,
                    FilledButton(
                      key: AppWidgetKeys.deleteAccountSubmitButton,
                      style: context.visuals.dangerButtonStyle,
                      onPressed: !_confirmed || _busy ? null : _delete,
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.deleteAccountSubmit),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _delete() async {
    if (_busy) return;
    final valid = _formKey.currentState?.validate() ?? false;
    setState(() {
      _passwordError = null;
      _refusal = null;
      _busy = valid;
    });
    if (!valid) return;
    final context = this.context;
    final l10n = context.l10n;
    try {
      await ref.read(authProvider.notifier).deleteAccount(_password.text);
      // The router leaves this screen once the session is gone.
    } on DioException catch (error) {
      if (!context.mounted) return;
      final data = error.response?.data;
      final code = data is Map ? data['code'] : null;
      setState(() {
        switch ((error.response?.statusCode, code)) {
          case (400, _):
            _passwordError = l10n.passwordIncorrect;
          case (409, 'account_has_open_activity'):
            _refusal = l10n.deleteAccountOpenActivity;
          case (409, 'seller_account_deletion'):
            _refusal = l10n.deleteAccountSeller;
          case (403, _):
            _refusal = l10n.deleteAccountAdmin;
          default:
            _refusal = friendlyError(error, l10n);
        }
      });
    } on Exception catch (error) {
      if (context.mounted) setState(() => _refusal = friendlyError(error, l10n));
    } finally {
      if (context.mounted) setState(() => _busy = false);
    }
  }
}
