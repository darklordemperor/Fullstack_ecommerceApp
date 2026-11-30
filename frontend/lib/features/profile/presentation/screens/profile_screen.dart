import 'dart:convert';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final picker = ImagePicker();
  bool editing = false;
  final name = TextEditingController();
  final lastname = TextEditingController();
  final age = TextEditingController();
  String gender = 'Other';
  String profileImage = '';

  @override
  void dispose() {
    name.dispose();
    lastname.dispose();
    age.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!editing) {
      name.text = user.name;
      lastname.text = user.lastname;
      age.text = '${user.age}';
      gender = user.gender.isEmpty ? 'Other' : user.gender;
      profileImage = user.profileImage ?? '';
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(tr(ref, 'Profile', 'โปรไฟล์')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 48,
                  child: ClipOval(
                    child: profileImage.isEmpty
                        ? Center(
                            child: Text(
                              user.initials,
                              style: const TextStyle(fontSize: 28),
                            ),
                          )
                        : AppProductImage(
                            image: profileImage,
                            width: 96,
                            height: 96,
                          ),
                  ),
                ),
                if (editing)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: IconButton.filled(
                      icon: const Icon(Icons.photo_camera_outlined),
                      onPressed: pickProfileImage,
                    ),
                  ),
              ],
            ),
          ),
          AppSpace.gapMd,
          Center(
            child: Text(
              user.fullName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Center(child: Text(user.email)),
          AppSpace.gapMd,
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: user.role.map((r) => Chip(label: Text(roleLabel(ref, r)))).toList(),
          ),
          if (!user.emailVerified) ...[
            AppSpace.gapMd,
            // The action sits below the text (not as a ListTile trailing)
            // so it still fits on narrow phones with large Thai text.
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.mark_email_unread_outlined,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    AppSpace.gapMd,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.l10n.emailNotVerified),
                          Text(user.email, style: Theme.of(context).textTheme.bodySmall),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              key: AppWidgetKeys.profileVerifyEmailButton,
                              onPressed: () => const VerifyEmailRoute().push<void>(context),
                              child: Text(context.l10n.verifyEmailAction),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          // Accounts created before consents were recorded, or after the
          // policy changed, are asked to review it. Nothing is blocked.
          if (user.acceptedPrivacyPolicyVersion != privacyPolicyVersion) ...[
            AppSpace.gapMd,
            Card(
              key: AppWidgetKeys.profilePrivacyBanner,
              child: ListTile(
                leading: Icon(Icons.policy_outlined, color: Theme.of(context).colorScheme.error),
                title: Text(context.l10n.privacyPolicyNeedsAcceptance),
                onTap: () => const PrivacySettingsRoute().push<void>(context),
              ),
            ),
          ],
          if (editing) ...[
            AppSpace.gapLg,
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: tr(ref, 'Name', 'ชื่อ')),
            ),
            AppSpace.gapSm,
            TextField(
              controller: lastname,
              decoration: InputDecoration(labelText: tr(ref, 'Lastname', 'นามสกุล')),
            ),
            AppSpace.gapSm,
            TextField(
              controller: age,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: tr(ref, 'Age', 'อายุ')),
            ),
            AppSpace.gapSm,
            DropdownButtonFormField<String>(
              initialValue: gender,
              decoration: InputDecoration(labelText: tr(ref, 'Gender', 'เพศ')),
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
            AppSpace.gapMd,
            ElevatedButton(
              onPressed: saveProfile,
              child: Text(tr(ref, 'Save Profile', 'บันทึกโปรไฟล์')),
            ),
          ] else ...[
            AppSpace.gapLg,
            _InfoTile(
              icon: Icons.cake_outlined,
              label: tr(ref, 'Age', 'อายุ'),
              value: '${user.age}',
            ),
            _InfoTile(
              icon: Icons.person_outline,
              label: tr(ref, 'Gender', 'เพศ'),
              value: user.gender.isEmpty
                  ? tr(ref, 'Not set', 'ยังไม่ได้ตั้งค่า')
                  : genderLabel(ref, user.gender),
            ),
            // Addresses are managed in the address book; the profile's
            // address is only the default entry's one-line mirror.
            ListTile(
              key: AppWidgetKeys.profileAddressesButton,
              leading: const Icon(Icons.location_on_outlined),
              title: Text(context.l10n.addressBookTitle),
              subtitle: Text(
                user.address?.isNotEmpty == true
                    ? user.address!
                    : tr(ref, 'Not set', 'ยังไม่ได้ตั้งค่า'),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => const AddressBookRoute().push<void>(context),
            ),
            ListTile(
              key: AppWidgetKeys.profilePrivacyButton,
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(context.l10n.privacySettingsTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => const PrivacySettingsRoute().push<void>(context),
            ),
            AppSpace.gapLg,
            ElevatedButton(
              onPressed: () => setState(() => editing = true),
              child: Text(tr(ref, 'Edit Profile', 'แก้ไขโปรไฟล์')),
            ),
          ],
          if (user.role.length == 1 && user.sellerStatus != 'pending')
            TextButton(
              onPressed: () => context.push('/seller-apply'),
              child: Text(tr(ref, 'Apply as Seller', 'สมัครเป็นผู้ขาย')),
            ),
          if (user.sellerStatus == 'pending')
            Center(
              child: Chip(
                label: Text(
                  tr(
                    ref,
                    'Seller application pending',
                    'ใบสมัครผู้ขายรอตรวจสอบ',
                  ),
                ),
              ),
            ),
          AppSpace.gapXl,
          OutlinedButton.icon(
            key: AppWidgetKeys.profileChangePasswordButton,
            icon: const Icon(Icons.lock_reset_outlined),
            onPressed: () => const ChangePasswordRoute().push<void>(context),
            label: Text(context.l10n.changePasswordTitle),
          ),
          AppSpace.gapSm,
          OutlinedButton(
            key: AppWidgetKeys.profileLogoutButton,
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
            child: Text(tr(ref, 'Logout', 'ออกจากระบบ')),
          ),
          // Customer self-service deletion; sellers and admins are told by the
          // API to use support instead.
          if (!user.isAdmin) ...[
            AppSpace.gapLg,
            TextButton(
              key: AppWidgetKeys.profileDeleteAccountButton,
              style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
              onPressed: () => const DeleteAccountRoute().push<void>(context),
              child: Text(context.l10n.deleteAccountTitle),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> pickProfileImage() async {
    if (!await ensureImagePermission(context, ImageSource.gallery)) return;
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 78,
      maxWidth: 800,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      profileImage = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    });
  }

  Future<void> saveProfile() async {
    final parsedAge = int.tryParse(age.text);
    if (name.text.trim().isEmpty ||
        lastname.text.trim().isEmpty ||
        parsedAge == null ||
        parsedAge < 18) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              ref,
              'Please complete name, age, and gender.',
              'กรุณากรอกชื่อ อายุ และเพศให้ครบถ้วน',
            ),
          ),
        ),
      );
      return;
    }
    // `address` is omitted: the API keeps the stored value, so a profile edit
    // never overwrites the address book (managed on its own screen).
    await ref.read(authProvider.notifier).updateProfile({
      'name': name.text.trim(),
      'lastname': lastname.text.trim(),
      'age': parsedAge,
      'gender': gender,
      'profile_image': profileImage,
    });
    if (mounted) setState(() => editing = false);
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}
