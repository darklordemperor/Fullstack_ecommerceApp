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
  final formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    // Signing out (account deleted, session expired) sets the message before
    // the router opens this screen, so the listener in build never sees it
    // change. Show the message present on arrival once.
    final message = ref.read(authProvider).message;
    if (message == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      ref.read(appMessengerProvider).show(context, message);
    });
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider.select((state) => state.message), (previous, next) {
      if (next != null && next != previous) {
        ref.read(appMessengerProvider).show(context, next);
      }
    });
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final loading = ref.watch(authProvider).loading;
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
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.shopping_bag_rounded,
                          color: colors.primary,
                          size: 42,
                        ),
                        AppSpace.gapMd,
                        Text(
                          context.l10n.welcomeBack,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium,
                        ),
                        AppSpace.gapSm,
                        Text(
                          context.l10n.signInToContinueShopping,
                          textAlign: TextAlign.center,
                          style:
                              theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        AppSpace.gapXl,
                        TextFormField(
                          key: AppWidgetKeys.loginEmailField,
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(
                            labelText: context.l10n.email,
                            prefixIcon: const Icon(Icons.mail_outline_rounded),
                          ),
                          validator: (value) => requiredField(
                            value,
                            context.l10n.required,
                          ),
                        ),
                        AppSpace.gapMd,
                        TextFormField(
                          key: AppWidgetKeys.loginPasswordField,
                          controller: password,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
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
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                          validator: (value) => requiredField(
                            value,
                            context.l10n.required,
                          ),
                        ),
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
                          child: Text(
                            loading ? context.l10n.signingIn : context.l10n.login,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            final next = GoRouterState.of(context).uri.queryParameters['next'];
                            RegisterRoute(next: carriedNext(next)).go(context);
                          },
                          child: Text(
                            context.l10n.donTHaveAnAccountRegister,
                          ),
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
      await ref.read(authProvider.notifier).login(email.text.trim(), password.text);
      if (context.mounted) {
        final next = GoRouterState.of(context).uri.queryParameters['next'];
        continueAfterSignIn(context, next);
      }
    } on DioException catch (e) {
      if (context.mounted) {
        showError(
          context,
          loginErrorMessage(
            e,
            thai: ref.read(appSettingsProvider).languageCode == 'th',
          ),
        );
      }
    }
  }
}

String loginErrorMessage(DioException error, {bool thai = false}) =>
    withApiErrorReference(_loginErrorMessage(error, thai: thai), error);

String _loginErrorMessage(DioException error, {bool thai = false}) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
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
void showError(BuildContext context, String message) =>
    ProviderScope.containerOf(context, listen: false)
        .read(appMessengerProvider)
        .show(context, message);
