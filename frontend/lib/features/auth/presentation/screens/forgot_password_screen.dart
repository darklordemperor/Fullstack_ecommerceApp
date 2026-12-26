import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/network/http_status_codes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/password_policy.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/change_password_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/widgets/resend_code_button.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Signed-out password recovery: send a code to the email, then set a new
/// password with it. The API answers "sent" for any address, so this screen
/// never says whether an account exists.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static const _cooldown = Duration(minutes: 1);

  final _emailForm = GlobalKey<FormState>();
  final _resetForm = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  bool _obscureNext = true;
  bool _obscureConfirm = true;
  DateTime _resendAt = .now();
  String? _codeError;
  String? _passwordError;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.forgotPasswordTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(AppSpace.lg),
              children: [
                if (!_codeSent) ...[
                  Text(l10n.forgotPasswordIntro),
                  AppSpace.gapLg,
                  Form(
                    key: _emailForm,
                    child: TextFormField(
                      key: AppWidgetKeys.forgotEmailField,
                      controller: _email,
                      keyboardType: .emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: .done,
                      onFieldSubmitted: (_) => _sendCode(),
                      decoration: InputDecoration(
                        labelText: l10n.emailLabel,
                        prefixIcon: const Icon(Icons.alternate_email),
                      ),
                      validator: (value) =>
                          _emailPattern.hasMatch(value?.trim() ?? '') ? null : l10n.emailInvalid,
                    ),
                  ),
                  AppSpace.gapXl,
                  FilledButton(
                    key: AppWidgetKeys.forgotSendCodeButton,
                    onPressed: _busy ? null : _sendCode,
                    child: AppBusyLabel(l10n.sendCode, busy: _busy),
                  ),
                ] else ...[
                  Text(l10n.codeSentTo(_email.text.trim())),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: _busy ? null : () => setState(() => _codeSent = false),
                      child: Text(l10n.changeEmail),
                    ),
                  ),
                  AppSpace.gapSm,
                  Form(
                    key: _resetForm,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: .stretch,
                        children: [
                          TextFormField(
                            key: AppWidgetKeys.forgotCodeField,
                            controller: _code,
                            keyboardType: .number,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            onChanged: (_) {
                              if (_codeError != null) setState(() => _codeError = null);
                            },
                            forceErrorText: _codeError,
                            decoration: InputDecoration(
                              labelText: l10n.codeLabel,
                              errorMaxLines: 3,
                              prefixIcon: const Icon(Icons.pin_outlined),
                            ),
                            validator: (value) =>
                                (value ?? '').length == 6 ? null : l10n.codeInvalid,
                          ),
                          AppSpace.gapMd,
                          TextFormField(
                            key: AppWidgetKeys.forgotNewPasswordField,
                            controller: _next,
                            obscureText: _obscureNext,
                            autofillHints: const [AutofillHints.newPassword],
                            onChanged: (_) {
                              if (_passwordError != null) setState(() => _passwordError = null);
                            },
                            forceErrorText: _passwordError,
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
                            validator: (value) => PasswordPolicy.isValid(value ?? '')
                                ? null
                                : l10n.passwordPolicyError,
                          ),
                          AppSpace.gapMd,
                          TextFormField(
                            key: AppWidgetKeys.forgotConfirmPasswordField,
                            controller: _confirm,
                            obscureText: _obscureConfirm,
                            autofillHints: const [AutofillHints.newPassword],
                            onFieldSubmitted: (_) => _reset(),
                            decoration: InputDecoration(
                              labelText: l10n.confirmNewPasswordLabel,
                              errorMaxLines: 3,
                              prefixIcon: const Icon(Icons.verified_user_outlined),
                              suffixIcon: PasswordVisibilityToggle(
                                obscured: _obscureConfirm,
                                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                              ),
                            ),
                            validator: (value) =>
                                value == _next.text ? null : l10n.passwordsMustMatch,
                          ),
                        ],
                      ),
                    ),
                  ),
                  AppSpace.gapXl,
                  FilledButton(
                    key: AppWidgetKeys.forgotResetButton,
                    onPressed: _busy ? null : _reset,
                    child: AppBusyLabel(l10n.forgotPasswordTitle, busy: _busy),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: ResendCodeButton(
                      availableAt: _resendAt,
                      onResend: _sendCode,
                      busy: _busy,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _sendCode() async {
    if (_busy) return;
    if (!_codeSent && !(_emailForm.currentState?.validate() ?? false)) return;
    final context = this.context;
    setState(() => _busy = true);
    try {
      await ref.read(authProvider.notifier).requestPasswordReset(_email.text.trim());
      if (!context.mounted) return;
      setState(() {
        _codeSent = true;
        _resendAt = .now().add(_cooldown);
      });
    } on Exception catch (error) {
      if (context.mounted) _showError(error);
    } finally {
      if (context.mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    if (_busy) return;
    final valid = _resetForm.currentState?.validate() ?? false;
    setState(() {
      _codeError = null;
      _passwordError = null;
      _busy = valid;
    });
    if (!valid) return;
    final context = this.context;
    try {
      await ref
          .read(authProvider.notifier)
          .resetPassword(_email.text.trim(), _code.text, _next.text);
      if (!context.mounted) return;
      ref.read(appMessengerProvider).show(context, context.l10n.passwordResetDone);
      if (context.canPop()) context.pop();
    } on DioException catch (error) {
      if (!context.mounted) return;
      final fields = error.response?.statusCode == HttpStatusCodes.badRequest
          ? error.response?.data
          : null;
      final errors = fields is Map ? fields['error'] : null;
      if (errors is Map && (errors.containsKey('code') || errors.containsKey('new_password'))) {
        setState(() {
          if (errors.containsKey('code')) _codeError = context.l10n.codeIncorrect;
          if (errors.containsKey('new_password')) _passwordError = context.l10n.passwordPolicyError;
        });
      } else {
        _showError(error);
      }
    } on Exception catch (error) {
      if (context.mounted) _showError(error);
    } finally {
      if (context.mounted) setState(() => _busy = false);
    }
  }

  void _showError(Object error) {
    ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
  }
}
