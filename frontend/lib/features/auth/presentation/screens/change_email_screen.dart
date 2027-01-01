import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/network/http_status_codes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/change_password_screen.dart';
import 'package:ecommerce_frontend/features/auth/presentation/widgets/emailed_code_field.dart';
import 'package:ecommerce_frontend/features/auth/presentation/widgets/resend_code_button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Moves the account to another email address: the password and the address
/// first, then the code that was mailed there. Nothing changes without it.
class ChangeEmailScreen extends ConsumerStatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  ConsumerState<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends ConsumerState<ChangeEmailScreen> {
  static const _cooldown = Duration(minutes: 1);
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _addressForm = GlobalKey<FormState>();
  final _codeForm = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  bool _obscure = true;
  DateTime _resendAt = .now();
  String? _emailError;
  String? _passwordError;
  String? _codeError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = ref.watch(authProvider.select((state) => state.user?.email)) ?? '';
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.changeEmailTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  if (!_codeSent) ...[
                    Text(l10n.changeEmailIntro(current)),
                    AppSpace.gapLg,
                    Form(
                      key: _addressForm,
                      child: Column(
                        children: [
                          TextFormField(
                            key: AppWidgetKeys.changeEmailNewField,
                            controller: _email,
                            keyboardType: .emailAddress,
                            autofillHints: const [AutofillHints.email],
                            textInputAction: .next,
                            onChanged: (_) {
                              if (_emailError != null) setState(() => _emailError = null);
                            },
                            forceErrorText: _emailError,
                            decoration: InputDecoration(
                              labelText: l10n.changeEmailNewLabel,
                              errorMaxLines: 3,
                              prefixIcon: const Icon(Icons.alternate_email),
                            ),
                            validator: (value) {
                              final email = value?.trim() ?? '';
                              if (!_emailPattern.hasMatch(email)) return l10n.emailInvalid;
                              if (email.toLowerCase() == current) return l10n.changeEmailUnchanged;
                              return null;
                            },
                          ),
                          AppSpace.gapMd,
                          TextFormField(
                            key: AppWidgetKeys.changeEmailPasswordField,
                            controller: _password,
                            obscureText: _obscure,
                            autofillHints: const [AutofillHints.password],
                            textInputAction: .done,
                            onChanged: (_) {
                              if (_passwordError != null) setState(() => _passwordError = null);
                            },
                            onFieldSubmitted: (_) => _sendCode(),
                            forceErrorText: _passwordError,
                            decoration: InputDecoration(
                              labelText: l10n.currentPasswordLabel,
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
                        ],
                      ),
                    ),
                    AppSpace.gapXl,
                    FilledButton(
                      key: AppWidgetKeys.changeEmailSendButton,
                      onPressed: _busy ? null : _sendCode,
                      child: AppBusyLabel(l10n.sendCode, busy: _busy),
                    ),
                  ] else ...[
                    Text(l10n.changeEmailCodeSent(_email.text.trim())),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: _busy ? null : () => setState(() => _codeSent = false),
                        child: Text(l10n.changeEmail),
                      ),
                    ),
                    AppSpace.gapSm,
                    Form(
                      key: _codeForm,
                      child: EmailedCodeField(
                        fieldKey: AppWidgetKeys.changeEmailCodeField,
                        controller: _code,
                        error: _codeError,
                        onEdited: () {
                          if (_codeError != null) setState(() => _codeError = null);
                        },
                        onSubmitted: _confirm,
                      ),
                    ),
                    AppSpace.gapLg,
                    FilledButton(
                      key: AppWidgetKeys.changeEmailConfirmButton,
                      onPressed: _busy ? null : _confirm,
                      child: AppBusyLabel(l10n.changeEmailTitle, busy: _busy),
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
      ),
    );
  }

  Future<void> _sendCode() => _run(() async {
    if (!_codeSent && !(_addressForm.currentState?.validate() ?? false)) return;
    final context = this.context;
    await ref.read(authProvider.notifier).requestEmailChange(_email.text.trim(), _password.text);
    if (!context.mounted) return;
    setState(() {
      _codeSent = true;
      _resendAt = .now().add(_cooldown);
    });
  });

  Future<void> _confirm() => _run(() async {
    if (!(_codeForm.currentState?.validate() ?? false)) return;
    final context = this.context;
    await ref.read(authProvider.notifier).confirmEmailChange(_code.text);
    if (!context.mounted) return;
    _showMessage(context.l10n.changeEmailDone(_email.text.trim()));
    if (context.canPop()) context.pop();
  });

  /// Runs one step at a time and puts what the server refused where it belongs.
  Future<void> _run(AsyncCallback step) async {
    if (_busy) return;
    final context = this.context;
    setState(() => _busy = true);
    try {
      await step();
    } on DioException catch (error) {
      if (context.mounted) _showRefusal(error);
    } on Exception catch (error) {
      if (context.mounted) _showMessage(friendlyError(error, context.l10n));
    } finally {
      if (context.mounted) setState(() => _busy = false);
    }
  }

  void _showRefusal(DioException error) {
    final l10n = context.l10n;
    final body = error.response?.data;
    final fields = body is Map ? body['error'] : null;
    switch (error.response?.statusCode) {
      case HttpStatusCodes.conflict:
        setState(() {
          _codeSent = false;
          _emailError = l10n.changeEmailTaken;
        });
      case HttpStatusCodes.tooManyRequests:
        _showMessage(l10n.changeEmailTooSoon);
      case HttpStatusCodes.badRequest when fields is Map:
        setState(() {
          if (fields.containsKey('code')) _codeError = l10n.codeIncorrect;
          if (fields.containsKey('new_email')) _emailError = l10n.emailInvalid;
          if (fields.containsKey('password')) {
            _codeSent = false;
            _passwordError = l10n.currentPasswordIncorrect;
          }
        });
      default:
        _showMessage(friendlyError(error, l10n));
    }
  }

  void _showMessage(String message) {
    ref.read(appMessengerProvider).show(context, message);
  }
}
