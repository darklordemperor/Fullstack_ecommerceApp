import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/network/http_status_codes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/widgets/resend_code_button.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Confirms the signed-in user's email with an emailed 6-digit code. The code
/// is sent only when the user asks, so reopening the screen sends nothing.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  static const _cooldown = Duration(minutes: 1);

  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  DateTime _resendAt = .now();
  String? _codeError;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final email = ref.watch(authProvider.select((auth) => auth.user?.email ?? ''));
    final verified = ref.watch(authProvider.select((auth) => auth.user?.emailVerified ?? false));
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.verifyEmailTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(AppSpace.lg),
              children: [
                if (verified)
                  ListTile(
                    leading: Icon(Icons.verified, color: Theme.of(context).colorScheme.primary),
                    title: Text(l10n.emailVerifiedDone),
                    subtitle: Text(email),
                  )
                else ...[
                  Text(l10n.verifyEmailIntro(email)),
                  AppSpace.gapLg,
                  if (!_codeSent)
                    FilledButton(
                      key: AppWidgetKeys.verifyEmailSendButton,
                      onPressed: _busy ? null : _sendCode,
                      child: _busyLabel(l10n.sendCode),
                    )
                  else ...[
                    Text(l10n.verifyEmailSent),
                    AppSpace.gapMd,
                    Form(
                      key: _formKey,
                      child: TextFormField(
                        key: AppWidgetKeys.verifyEmailCodeField,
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
                        onFieldSubmitted: (_) => _verify(),
                        forceErrorText: _codeError,
                        decoration: InputDecoration(
                          labelText: l10n.codeLabel,
                          errorMaxLines: 3,
                          prefixIcon: const Icon(Icons.pin_outlined),
                        ),
                        validator: (value) => (value ?? '').length == 6 ? null : l10n.codeInvalid,
                      ),
                    ),
                    AppSpace.gapLg,
                    FilledButton(
                      key: AppWidgetKeys.verifyEmailSubmitButton,
                      onPressed: _busy ? null : _verify,
                      child: _busyLabel(l10n.verifyEmailSubmit),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _busyLabel(String label) => _busy
      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
      : Text(label);

  Future<void> _sendCode() async {
    if (_busy) return;
    final context = this.context;
    setState(() => _busy = true);
    try {
      await ref.read(authProvider.notifier).requestEmailVerification();
      if (!context.mounted) return;
      setState(() {
        _codeSent = true;
        _resendAt = .now().add(_cooldown);
      });
    } on DioException catch (error) {
      if (!context.mounted) return;
      if (error.response?.statusCode == HttpStatusCodes.tooManyRequests) {
        // A code from the last minute is still valid: let the user enter it.
        setState(() {
          _codeSent = true;
          _resendAt = .now().add(_cooldown);
        });
        _showMessage(context.l10n.codeRecentlySent);
      } else {
        _showMessage(friendlyError(error, context.l10n));
      }
    } on Exception catch (error) {
      if (context.mounted) _showMessage(friendlyError(error, context.l10n));
    } finally {
      if (context.mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_busy) return;
    final valid = _formKey.currentState?.validate() ?? false;
    setState(() {
      _codeError = null;
      _busy = valid;
    });
    if (!valid) return;
    final context = this.context;
    try {
      await ref.read(authProvider.notifier).verifyEmail(_code.text);
      if (!context.mounted) return;
      _showMessage(context.l10n.emailVerifiedDone);
      if (context.canPop()) context.pop();
    } on DioException catch (error) {
      if (!context.mounted) return;
      if (error.response?.statusCode == HttpStatusCodes.badRequest) {
        setState(() => _codeError = context.l10n.codeIncorrect);
      } else {
        _showMessage(friendlyError(error, context.l10n));
      }
    } on Exception catch (error) {
      if (context.mounted) _showMessage(friendlyError(error, context.l10n));
    } finally {
      if (context.mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ref.read(appMessengerProvider).show(context, message);
  }
}
