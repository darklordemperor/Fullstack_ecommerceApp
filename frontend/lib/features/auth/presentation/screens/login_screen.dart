import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/network/api_error_reference.dart';
import 'package:ecommerce_frontend/core/router/app_router.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final _twoFactorCode = TextEditingController();

  /// The API asked for the second step after a right password.
  bool _needsCode = false;
  final formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    _twoFactorCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Why the user was signed out (account deleted, session expired). It is
    // set before the router opens this screen, so it is part of the form
    // rather than a message that would need a frame to show.
    final signedOutMessage = switch (ref.watch(
      authProvider.select((state) => state.signOutReason),
    )) {
      .sessionExpired => context.l10n.signOutSessionExpired,
      .sessionNotRestored => context.l10n.signOutSessionNotRestored,
      .accountDeleted => context.l10n.accountDeleted,
      null => null,
    };
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final loading = ref.watch(authProvider.select((auth) => auth.loading));
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            margin: const EdgeInsets.all(AppSpace.lg),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.xl),
              child: Form(
                key: formKey,
                child: AutofillGroup(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: .min,
                      crossAxisAlignment: .stretch,
                      children: [
                        Icon(Icons.shopping_bag_rounded, color: colors.primary, size: 42),
                        AppSpace.gapMd,
                        Text(
                          context.l10n.welcomeBack,
                          textAlign: .center,
                          style: theme.textTheme.headlineMedium,
                        ),
                        AppSpace.gapSm,
                        Text(
                          context.l10n.signInToContinueShopping,
                          textAlign: .center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        if (signedOutMessage != null) ...[
                          AppSpace.gapMd,
                          Semantics(
                            liveRegion: true,
                            child: DecoratedBox(
                              key: AppWidgetKeys.loginSignedOutMessage,
                              decoration: BoxDecoration(
                                color: colors.secondaryContainer,
                                borderRadius: AppRadius.brMd,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpace.md),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      color: colors.onSecondaryContainer,
                                    ),
                                    AppSpace.gapSm,
                                    Expanded(
                                      child: Text(
                                        signedOutMessage,
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          color: colors.onSecondaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                        AppSpace.gapXl,
                        TextFormField(
                          key: AppWidgetKeys.loginEmailField,
                          controller: email,
                          keyboardType: .emailAddress,
                          textInputAction: .next,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(
                            labelText: context.l10n.email,
                            prefixIcon: const Icon(Icons.mail_outline_rounded),
                          ),
                          validator: (value) => requiredField(value, context.l10n.required),
                        ),
                        AppSpace.gapMd,
                        TextFormField(
                          key: AppWidgetKeys.loginPasswordField,
                          controller: password,
                          obscureText: _obscurePassword,
                          textInputAction: .done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: loading ? null : (_) => submit(),
                          decoration: InputDecoration(
                            labelText: context.l10n.password,
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? context.l10n.showPassword
                                  : context.l10n.hidePassword,
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                          validator: (value) => requiredField(value, context.l10n.required),
                        ),
                        if (_needsCode) ...[
                          AppSpace.gapMd,
                          TextFormField(
                            key: AppWidgetKeys.loginTwoFactorField,
                            controller: _twoFactorCode,
                            autofocus: true,
                            autocorrect: false,
                            enableSuggestions: false,
                            textInputAction: .done,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            onFieldSubmitted: loading ? null : (_) => submit(),
                            decoration: InputDecoration(
                              labelText: context.l10n.twoFactorCode,
                              helperText: context.l10n.twoFactorCodeHelp,
                              helperMaxLines: 3,
                              prefixIcon: const Icon(Icons.verified_user_outlined),
                            ),
                            validator: (value) => requiredField(value, context.l10n.required),
                          ),
                        ],
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            key: AppWidgetKeys.loginForgotPasswordButton,
                            onPressed: () => ForgotPasswordRoute(
                              email: email.text.trim().isEmpty ? null : email.text.trim(),
                            ).push<void>(context),
                            child: Text(context.l10n.forgotPasswordLink),
                          ),
                        ),
                        AppSpace.gapSm,
                        ElevatedButton(
                          key: AppWidgetKeys.loginSubmitButton,
                          onPressed: loading ? null : submit,
                          child: Text(loading ? context.l10n.signingIn : context.l10n.login),
                        ),
                        TextButton(
                          onPressed: () {
                            final next = GoRouterState.of(context).uri.queryParameters['next'];
                            RegisterRoute(next: carriedNext(next)).go(context);
                          },
                          child: Text(context.l10n.donTHaveAnAccountRegister),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> submit() async {
    final context = this.context;
    if (!formKey.currentState!.validate()) return;
    try {
      await ref
          .read(authProvider.notifier)
          .login(
            email.text.trim(),
            password.text,
            twoFactorCode: _needsCode ? _twoFactorCode.text.trim() : null,
          );
      if (context.mounted) {
        final next = GoRouterState.of(context).uri.queryParameters['next'];
        continueAfterSignIn(context, next);
      }
    } on DioException catch (e) {
      if (!context.mounted) return;
      final data = e.response?.data;
      final code = data is Map ? data['code'] : null;
      if (code == 'two_factor_required') {
        setState(() => _needsCode = true);
      } else if (code == 'two_factor_invalid') {
        _twoFactorCode.clear();
        showError(context, context.l10n.twoFactorCodeInvalid);
      } else {
        showError(
          context,
          loginErrorMessage(e, thai: ref.read(appSettingsProvider).languageCode == 'th'),
        );
      }
    }
  }
}

String loginErrorMessage(DioException error, {bool thai = false}) =>
    withApiErrorReference(_loginErrorMessage(error, thai: thai), error);

String _loginErrorMessage(DioException error, {bool thai = false}) {
  switch (error.type) {
    case .connectionTimeout:
    case .sendTimeout:
    case .receiveTimeout:
    case .connectionError:
      return thai
          ? 'ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้ กรุณาลองอีกครั้ง'
          : 'Cannot connect to the server. Please try again.';
    default:
      final data = error.response?.data;
      if (data is Map && data['error'] != null) {
        return data['error'].toString();
      }
      return thai ? 'เข้าสู่ระบบไม่สำเร็จ' : 'Login failed';
  }
}

String? requiredField(String? value, [String message = 'Required']) =>
    value == null || value.trim().isEmpty ? message : null;
void showError(BuildContext context, String message) => ProviderScope.containerOf(
  context,
  listen: false,
).read(appMessengerProvider).show(context, message);
