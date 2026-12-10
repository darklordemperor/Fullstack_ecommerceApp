import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/password_policy.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Lets a signed-in customer change their password. The server ends every
/// other session; this device keeps the fresh token pair it returns.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

/// Server field errors, translated from the API's validation map.
enum _ServerFieldError { currentIncorrect, currentRequired, unchanged, policy }

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNext = true;
  bool _obscureConfirm = true;
  bool _submitting = false;
  _ServerFieldError? _currentError;
  _ServerFieldError? _nextError;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(l10n.changePasswordTitle),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _formKey,
              child: AutofillGroup(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpace.lg),
                  children: [
                    Text(
                      l10n.changePasswordIntro,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    AppSpace.gapLg,
                    TextFormField(
                      key: AppWidgetKeys.changePasswordCurrentField,
                      controller: _current,
                      obscureText: _obscureCurrent,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.password],
                      onChanged: (_) => _clearServerError(current: true),
                      // Server errors are forced so they disappear as soon as
                      // the user edits the field, without re-validating the form.
                      forceErrorText: _currentError == null ? null : _message(_currentError!),
                      decoration: InputDecoration(
                        labelText: l10n.currentPasswordLabel,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: PasswordVisibilityToggle(
                          obscured: _obscureCurrent,
                          onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return l10n.currentPasswordRequired;
                        return null;
                      },
                    ),
                    AppSpace.gapMd,
                    TextFormField(
                      key: AppWidgetKeys.changePasswordNewField,
                      controller: _next,
                      obscureText: _obscureNext,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      onChanged: (_) => _clearServerError(current: false),
                      forceErrorText: _nextError == null ? null : _message(_nextError!),
                      decoration: InputDecoration(
                        labelText: l10n.newPasswordLabel,
                        helperText: l10n.passwordPolicyHint,
                        helperMaxLines: 3,
                        errorMaxLines: 3,
                        prefixIcon: const Icon(Icons.password_rounded),
                        suffixIcon: PasswordVisibilityToggle(
                          obscured: _obscureNext,
                          onPressed: () => setState(() => _obscureNext = !_obscureNext),
                        ),
                      ),
                      validator: (value) {
                        final password = value ?? '';
                        if (!PasswordPolicy.isValid(password)) return l10n.passwordPolicyError;
                        if (password == _current.text) return l10n.passwordUnchanged;
                        return null;
                      },
                    ),
                    AppSpace.gapMd,
                    TextFormField(
                      key: AppWidgetKeys.changePasswordConfirmField,
                      controller: _confirm,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: l10n.confirmNewPasswordLabel,
                        errorMaxLines: 3,
                        prefixIcon: const Icon(Icons.verified_user_outlined),
                        suffixIcon: PasswordVisibilityToggle(
                          obscured: _obscureConfirm,
                          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                        ),
                      ),
                      validator: (value) => value == _next.text ? null : l10n.passwordsMustMatch,
                    ),
                    AppSpace.gapXl,
                    FilledButton(
                      key: AppWidgetKeys.changePasswordSubmitButton,
                      onPressed: _submitting ? null : _submit,
                      child: _submitting
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.changePasswordTitle),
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

  String _message(_ServerFieldError error) {
    final l10n = context.l10n;
    return switch (error) {
      _ServerFieldError.currentIncorrect => l10n.currentPasswordIncorrect,
      _ServerFieldError.currentRequired => l10n.currentPasswordRequired,
      _ServerFieldError.unchanged => l10n.passwordUnchanged,
      _ServerFieldError.policy => l10n.passwordPolicyError,
    };
  }

  void _clearServerError({required bool current}) {
    if (current && _currentError != null) setState(() => _currentError = null);
    if (!current && _nextError != null) setState(() => _nextError = null);
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _currentError = null;
      _nextError = null;
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final context = this.context;
    setState(() => _submitting = true);
    try {
      await ref.read(authProvider.notifier).changePassword(_current.text, _next.text);
      if (!context.mounted) return;
      ref.read(appMessengerProvider).show(context, context.l10n.passwordChanged);
      // Opened from the profile screen, so there is always a page to return to;
      // a direct deep link instead stays here with the form cleared.
      if (context.canPop()) {
        context.pop();
      } else {
        _current.clear();
        _next.clear();
        _confirm.clear();
      }
    } on DioException catch (error) {
      if (!context.mounted) return;
      if (!_applyFieldErrors(error)) _showError(error);
    } on Exception catch (error) {
      if (context.mounted) _showError(error);
    } finally {
      if (context.mounted) setState(() => _submitting = false);
    }
  }

  /// Maps the API's `{error: {field: message}}` validation body onto the form.
  /// Returns false when the response is not a field-level validation error.
  bool _applyFieldErrors(DioException error) {
    final data = error.response?.data;
    if (error.response?.statusCode != 400 || data is! Map) return false;
    final fields = data['error'];
    if (fields is! Map) return false;

    final current = fields['current_password']?.toString();
    final next = fields['new_password']?.toString();
    if (current == null && next == null) return false;
    setState(() {
      if (current != null) {
        _currentError = current.contains('incorrect')
            ? _ServerFieldError.currentIncorrect
            : _ServerFieldError.currentRequired;
      }
      if (next != null) {
        _nextError =
            next.contains('different') ? _ServerFieldError.unchanged : _ServerFieldError.policy;
      }
    });
    return true;
  }

  void _showError(Object error) {
    ref.read(appMessengerProvider).show(context, friendlyError(error));
  }
}

/// Show/hide control for a password field, with a localized tooltip.
class PasswordVisibilityToggle extends StatelessWidget {
  const PasswordVisibilityToggle({
    super.key,
    required this.obscured,
    required this.onPressed,
  });

  final bool obscured;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IconButton(
      tooltip: obscured ? l10n.showPassword : l10n.hidePassword,
      icon: Icon(obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined),
      onPressed: onPressed,
    );
  }
}
