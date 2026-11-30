import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/router/app_router.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/password_policy.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final lastname = TextEditingController();
  final age = TextEditingController();
  final address = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  final picker = ImagePicker();
  String gender = 'Other';
  String profileImage = '';
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedPrivacy = false;
  bool _marketingOptIn = false;

  @override
  void dispose() {
    name.dispose();
    lastname.dispose();
    age.dispose();
    address.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final loading = ref.watch(authProvider).loading;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/login'),
        title: Text(tr(ref, 'Create Account', 'สร้างบัญชี')),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Form(
              key: formKey,
              child: AutofillGroup(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.lg,
                    AppSpace.md,
                    AppSpace.lg,
                    AppSpace.xl,
                  ),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpace.lg),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: .10),
                        borderRadius: AppRadius.brXl,
                        border: Border.all(
                          color: colors.primary.withValues(alpha: .16),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: AppRadius.brLg,
                            ),
                            child: Icon(
                              Icons.person_add_alt_1_rounded,
                              color: colors.primary,
                            ),
                          ),
                          AppSpace.gapMd,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr(ref, 'Buyer account', 'บัญชีผู้ซื้อ'),
                                  style: theme.textTheme.headlineSmall,
                                ),
                                AppSpace.gapXs,
                                Text(
                                  tr(
                                    ref,
                                    'Create your shopping profile.',
                                    'สร้างโปรไฟล์สำหรับการซื้อสินค้า',
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSpace.gapLg,
                    AppInfoPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SectionTitle(
                            icon: Icons.badge_outlined,
                            title: tr(ref, 'Personal details', 'ข้อมูลส่วนตัว'),
                          ),
                          AppSpace.gapMd,
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 36,
                                backgroundColor: colors.primary.withValues(alpha: .10),
                                child: ClipOval(
                                  child: profileImage.isEmpty
                                      ? Icon(
                                          Icons.person_outline_rounded,
                                          color: colors.primary,
                                          size: 34,
                                        )
                                      : AppProductImage(
                                          image: profileImage,
                                          width: 72,
                                          height: 72,
                                          semanticLabel: tr(
                                            ref,
                                            'Profile photo',
                                            'รูปโปรไฟล์',
                                          ),
                                        ),
                                ),
                              ),
                              AppSpace.gapMd,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr(ref, 'Profile photo', 'รูปโปรไฟล์'),
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    AppSpace.gapSm,
                                    Wrap(
                                      spacing: AppSpace.sm,
                                      runSpacing: AppSpace.sm,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: () => pickProfileImage(
                                            ImageSource.gallery,
                                          ),
                                          icon: const Icon(Icons.photo_outlined),
                                          label: Text(
                                            tr(ref, 'Gallery', 'แกลเลอรี'),
                                          ),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: () => pickProfileImage(
                                            ImageSource.camera,
                                          ),
                                          icon: const Icon(
                                            Icons.photo_camera_outlined,
                                          ),
                                          label: Text(tr(ref, 'Camera', 'กล้อง')),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          AppSpace.gapMd,
                          TextFormField(
                            controller: name,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            autofillHints: const [AutofillHints.givenName],
                            decoration: InputDecoration(
                              labelText: tr(ref, 'Name', 'ชื่อ'),
                              prefixIcon: const Icon(Icons.person_outline_rounded),
                            ),
                            validator: (value) => _requiredField(
                              value,
                              tr(ref, 'Required', 'จำเป็นต้องกรอก'),
                            ),
                          ),
                          AppSpace.gapMd,
                          TextFormField(
                            controller: lastname,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            autofillHints: const [AutofillHints.familyName],
                            decoration: InputDecoration(
                              labelText: tr(ref, 'Lastname', 'นามสกุล'),
                              prefixIcon: const Icon(Icons.person_search_outlined),
                            ),
                            validator: (value) => _requiredField(
                              value,
                              tr(ref, 'Required', 'จำเป็นต้องกรอก'),
                            ),
                          ),
                          AppSpace.gapMd,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: TextFormField(
                                  controller: age,
                                  textInputAction: TextInputAction.next,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(3),
                                  ],
                                  decoration: InputDecoration(
                                    labelText: tr(ref, 'Age', 'อายุ'),
                                    prefixIcon: const Icon(Icons.cake_outlined),
                                  ),
                                  validator: (v) => (int.tryParse(v ?? '') ?? 0) < 18
                                      ? tr(
                                          ref,
                                          'Must be at least 18',
                                          'ต้องมีอายุอย่างน้อย 18 ปี',
                                        )
                                      : null,
                                ),
                              ),
                              AppSpace.gapMd,
                              SizedBox(
                                width: double.infinity,
                                child: DropdownButtonFormField<String>(
                                  initialValue: gender,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    labelText: tr(ref, 'Gender', 'เพศ'),
                                    prefixIcon: const Icon(Icons.wc_outlined),
                                  ),
                                  items: const ['Female', 'Male', 'Other']
                                      .map(
                                        (value) => DropdownMenuItem(
                                          value: value,
                                          child: Text(genderLabel(ref, value)),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) => setState(() => gender = value ?? gender),
                                ),
                              ),
                            ],
                          ),
                          AppSpace.gapMd,
                          TextFormField(
                            controller: address,
                            minLines: 2,
                            maxLines: 3,
                            autofillHints: const [
                              AutofillHints.fullStreetAddress,
                            ],
                            decoration: InputDecoration(
                              labelText: tr(
                                ref,
                                'Delivery address',
                                'ที่อยู่จัดส่ง',
                              ),
                              prefixIcon: const Icon(Icons.location_on_outlined),
                            ),
                            validator: (value) => _requiredField(
                              value,
                              tr(ref, 'Required', 'จำเป็นต้องกรอก'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSpace.gapMd,
                    AppInfoPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _SectionTitle(
                            icon: Icons.lock_outline_rounded,
                            title: tr(ref, 'Sign-in details', 'ข้อมูลเข้าสู่ระบบ'),
                          ),
                          AppSpace.gapMd,
                          TextFormField(
                            controller: email,
                            textInputAction: TextInputAction.next,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            decoration: InputDecoration(
                              labelText: tr(ref, 'Email', 'อีเมล'),
                              prefixIcon: const Icon(Icons.mail_outline_rounded),
                            ),
                            validator: (v) => (v ?? '').contains('@')
                                ? null
                                : tr(
                                    ref,
                                    'Valid email required',
                                    'กรุณากรอกอีเมลให้ถูกต้อง',
                                  ),
                          ),
                          AppSpace.gapMd,
                          TextFormField(
                            controller: password,
                            textInputAction: TextInputAction.next,
                            obscureText: _obscurePassword,
                            autofillHints: const [AutofillHints.newPassword],
                            decoration: InputDecoration(
                              labelText: tr(ref, 'Password', 'รหัสผ่าน'),
                              helperText: context.l10n.passwordPolicyHint,
                              helperMaxLines: 3,
                              errorMaxLines: 3,
                              prefixIcon: const Icon(Icons.password_rounded),
                              suffixIcon: _ObscureToggle(
                                obscured: _obscurePassword,
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                            ),
                            validator: (v) => PasswordPolicy.isValid(v ?? '')
                                ? null
                                : context.l10n.passwordPolicyError,
                          ),
                          AppSpace.gapMd,
                          TextFormField(
                            controller: confirm,
                            obscureText: _obscureConfirm,
                            autofillHints: const [AutofillHints.newPassword],
                            decoration: InputDecoration(
                              labelText: tr(
                                ref,
                                'Confirm Password',
                                'ยืนยันรหัสผ่าน',
                              ),
                              prefixIcon: const Icon(Icons.verified_user_outlined),
                              suffixIcon: _ObscureToggle(
                                obscured: _obscureConfirm,
                                onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                ),
                              ),
                            ),
                            validator: (v) => v == password.text
                                ? null
                                : tr(
                                    ref,
                                    'Passwords must match',
                                    'รหัสผ่านต้องตรงกัน',
                                  ),
                          ),
                        ],
                      ),
                    ),
                    AppSpace.gapMd,
                    // PDPA: the policy must be accepted; marketing is a
                    // separate, optional choice that starts unticked.
                    FormField<bool>(
                      initialValue: false,
                      validator: (_) =>
                          _acceptedPrivacy ? null : context.l10n.registerAcceptPrivacyRequired,
                      builder: (field) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CheckboxListTile(
                            key: AppWidgetKeys.registerPrivacyCheckbox,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: _acceptedPrivacy,
                            onChanged: (value) {
                              setState(() => _acceptedPrivacy = value ?? false);
                              field.didChange(_acceptedPrivacy);
                            },
                            title: Text(context.l10n.registerAcceptPrivacy),
                            subtitle: field.errorText == null
                                ? null
                                : Text(
                                    field.errorText!,
                                    style: TextStyle(color: colors.error),
                                  ),
                          ),
                          TextButton(
                            key: AppWidgetKeys.registerPrivacyPolicyLink,
                            onPressed: () => const PrivacyPolicyRoute().push<void>(context),
                            child: Text(context.l10n.readPrivacyPolicy),
                          ),
                        ],
                      ),
                    ),
                    CheckboxListTile(
                      key: AppWidgetKeys.registerMarketingCheckbox,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _marketingOptIn,
                      onChanged: (value) => setState(() => _marketingOptIn = value ?? false),
                      title: Text(context.l10n.registerMarketingOptIn),
                    ),
                    AppSpace.gapLg,
                    ElevatedButton.icon(
                      onPressed: loading ? null : submit,
                      icon: loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.arrow_forward_rounded),
                      label: Text(
                        loading
                            ? tr(ref, 'Creating...', 'กำลังสร้างบัญชี...')
                            : tr(ref, 'Create account', 'สร้างบัญชี'),
                      ),
                    ),
                    AppSpace.gapSm,
                    TextButton(
                      onPressed: () => context.go('/login'),
                      child: Text(
                        tr(
                          ref,
                          'Already have an account? Login',
                          'มีบัญชีอยู่แล้ว? เข้าสู่ระบบ',
                        ),
                      ),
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

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    try {
      await ref.read(authProvider.notifier).register({
        'name': name.text.trim(),
        'lastname': lastname.text.trim(),
        'age': int.parse(age.text),
        'gender': gender,
        'address': address.text.trim(),
        'profile_image': profileImage,
        'email': email.text.trim(),
        'password': password.text,
        'confirm_password': confirm.text,
        'accept_privacy_policy': _acceptedPrivacy,
        'privacy_policy_version': privacyPolicyVersion,
        'marketing_opt_in': _marketingOptIn,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                ref,
                'Account created. You are signed in.',
                'สร้างบัญชีแล้ว เข้าสู่ระบบเรียบร้อย',
              ),
            ),
          ),
        );
        final next = GoRouterState.of(context).uri.queryParameters['next'];
        context.go(postLoginLocation(next));
      }
    } on DioException catch (e) {
      if (mounted) {
        final responseData = e.response?.data;
        final responseError =
            responseData is Map<String, dynamic> ? responseData['error'] as Object? : null;
        // The server requires a newer policy than this build shows.
        final policyOutdated =
            responseError is Map && responseError.containsKey('privacy_policy_version');
        _showError(
          context,
          policyOutdated
              ? context.l10n.privacyPolicyOutdated
              : responseError?.toString() ?? tr(ref, 'Registration failed', 'สมัครสมาชิกไม่สำเร็จ'),
        );
      }
    }
  }

  Future<void> pickProfileImage(ImageSource source) async {
    if (!await ensureImagePermission(context, source)) return;
    final picked = await picker.pickImage(source: source, imageQuality: 78, maxWidth: 800);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      profileImage = profileImageDataUri(bytes);
    });
  }
}

String profileImageDataUri(List<int> bytes) {
  return 'data:image/jpeg;base64,${base64Encode(bytes)}';
}

/// Show/hide toggle for password fields.
class _ObscureToggle extends StatelessWidget {
  const _ObscureToggle({required this.obscured, required this.onPressed});

  final bool obscured;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: obscured ? 'Show password' : 'Hide password',
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
      onPressed: onPressed,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: .10),
            borderRadius: AppRadius.brMd,
          ),
          child: Icon(icon, size: 19, color: colors.primary),
        ),
        AppSpace.gapSm,
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}

String? _requiredField(String? value, [String message = 'Required']) {
  return value == null || value.trim().isEmpty ? message : null;
}

void _showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
