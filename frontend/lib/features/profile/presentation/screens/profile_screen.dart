import 'dart:async';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/extensions/scroll_insets.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/media/image_upload.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/profile/presentation/widgets/account_hub_sections.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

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

  /// Chosen while editing; null keeps what the account has.
  String? _newGender;

  @override
  void dispose() {
    name.dispose();
    lastname.dispose();
    age.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    final context = this.context;
    await ref.read(authProvider.notifier).logout();
    if (context.mounted) const LoginRoute().go(context);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider.select((auth) => auth.user));
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final profileImage = user.profileImage ?? '';

    return Scaffold(
      // The account tab root: no back button, the bottom bar leaves it.
      appBar: AppBar(title: Text(context.l10n.profile)),
      body: SingleChildScrollView(
        padding: context.clearBottomInset(const .all(AppSpace.lg)),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Center(
              child: Stack(
                children: [
                  AppBrandSurface(
                    raised: true,
                    borderRadius: AppRadius.brPill,
                    padding: const EdgeInsets.all(AppSpace.xs),
                    child: CircleAvatar(
                      radius: 48,
                      child: ClipOval(
                        child: profileImage.isEmpty
                            ? Center(
                                child: Text(user.initials, style: const TextStyle(fontSize: 28)),
                              )
                            : AppProductImage(image: profileImage, width: 96, height: 96),
                      ),
                    ),
                  ),
                  if (editing)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: IconButton.filled(
                        key: AppWidgetKeys.profilePhotoButton,
                        tooltip: context.l10n.changeProfilePhoto,
                        icon: const Icon(Icons.photo_camera_outlined),
                        onPressed: pickProfileImage,
                      ),
                    ),
                ],
              ),
            ),
            AppSpace.gapMd,
            Center(
              child: AppGradientText(
                user.fullName,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: .w900),
              ),
            ),
            Center(child: Text(user.email)),
            AppSpace.gapMd,
            Wrap(
              spacing: 8,
              alignment: .center,
              children: [for (final role in user.role) Chip(label: Text(roleLabel(context, role)))],
            ),
            if (!user.emailVerified) ...[
              AppSpace.gapMd,
              // The action sits below the text (not as a ListTile trailing)
              // so it still fits on narrow phones with large Thai text.
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: Row(
                    crossAxisAlignment: .start,
                    children: [
                      Icon(
                        Icons.mark_email_unread_outlined,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      AppSpace.gapMd,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: .start,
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
            ], // Accounts created before consents were recorded, or after the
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
                decoration: InputDecoration(labelText: context.l10n.name),
              ),
              AppSpace.gapSm,
              TextField(
                controller: lastname,
                decoration: InputDecoration(labelText: context.l10n.lastname),
              ),
              AppSpace.gapSm,
              TextField(
                controller: age,
                keyboardType: .number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: context.l10n.age),
              ),
              AppSpace.gapSm,
              DropdownButtonFormField<String>(
                initialValue: user.gender.isEmpty ? 'Other' : user.gender,
                decoration: InputDecoration(labelText: context.l10n.gender),
                items: [
                  for (final value in const ['Female', 'Male', 'Other'])
                    DropdownMenuItem(value: value, child: Text(genderLabel(context, value))),
                ],
                onChanged: (value) => _newGender = value,
              ),
              AppSpace.gapMd,
              ElevatedButton(onPressed: saveProfile, child: Text(context.l10n.saveProfile)),
            ] else ...[
              AppSpace.gapMd,
              const AccountShoppingSection(),
              AccountSectionHeader(title: context.l10n.profile),
              ProfileInfoTile(
                icon: Icons.cake_outlined,
                label: context.l10n.age,
                value: '${user.age}',
              ),
              ProfileInfoTile(
                icon: Icons.person_outline,
                label: context.l10n.gender,
                value: user.gender.isEmpty
                    ? context.l10n.notSet
                    : genderLabel(context, user.gender),
              ),
              // Addresses are managed in the address book; the profile's
              // address is only the default entry's one-line mirror.
              ListTile(
                key: AppWidgetKeys.profileAddressesButton,
                leading: const Icon(Icons.location_on_outlined),
                title: Text(context.l10n.addressBookTitle),
                subtitle: Text(
                  user.address?.isNotEmpty == true ? user.address! : context.l10n.notSet,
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
              const AccountPreferencesSection(),
              AppSpace.gapLg,
              ElevatedButton(
                key: AppWidgetKeys.profileEditButton,
                onPressed: _startEditing,
                child: Text(context.l10n.editProfile),
              ),
            ],
            if (user.role.length == 1 && user.sellerStatus != 'pending')
              TextButton(
                onPressed: () => const SellerApplyRoute().push<void>(context),
                child: Text(context.l10n.applyAsSeller),
              ),
            if (user.sellerStatus == 'pending')
              Center(child: Chip(label: Text(context.l10n.sellerApplicationPending))),
            AppSpace.gapXl,
            OutlinedButton.icon(
              key: AppWidgetKeys.profileChangePasswordButton,
              icon: const Icon(Icons.lock_reset_outlined),
              onPressed: () => const ChangePasswordRoute().push<void>(context),
              label: Text(context.l10n.changePasswordTitle),
            ),
            AppSpace.gapSm,
            OutlinedButton.icon(
              key: AppWidgetKeys.profileChangeEmailButton,
              icon: const Icon(Icons.alternate_email),
              onPressed: () => const ChangeEmailRoute().push<void>(context),
              label: Text(context.l10n.changeEmailTitle),
            ),
            AppSpace.gapSm,
            OutlinedButton.icon(
              key: AppWidgetKeys.profileDevicesButton,
              icon: const Icon(Icons.devices_outlined),
              onPressed: () => const SignedInDevicesRoute().push<void>(context),
              label: Text(context.l10n.devicesTitle),
            ),
            AppSpace.gapSm,
            OutlinedButton(
              key: AppWidgetKeys.profileLogoutButton,
              onPressed: () => unawaited(_logout()),
              child: Text(context.l10n.logout),
            ), // Customer self-service deletion; sellers and admins are told by the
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
      ),
    );
  }

  Future<void> pickProfileImage() async {
    final context = this.context;
    if (!await ensureImagePermission(context, .gallery)) return;
    final picked = await picker.pickImage(source: .gallery, imageQuality: 78, maxWidth: 800);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!context.mounted) return;
    final messenger = ref.read(appMessengerProvider).of(context);
    final l10n = context.l10n;
    final failed = l10n.imageUploadFailed;
    try {
      // The photo is uploaded and applied at once; the profile keeps only
      // its reference.
      await ref
          .read(imageUploadRepositoryProvider)
          .uploadProfileImage(bytes, picked.name.isEmpty ? 'profile.jpg' : picked.name);
      await ref.read(authProvider.notifier).refreshMe();
    } on DioException catch (error) {
      messenger.show(friendlyError(error, l10n));
    } on Exception {
      messenger.show(failed);
    }
  }

  void _startEditing() {
    final user = ref.read(authProvider).user;
    if (user == null) return;
    name.text = user.name;
    lastname.text = user.lastname;
    age.text = '${user.age}';
    _newGender = null;
    setState(() => editing = true);
  }

  Future<void> saveProfile() async {
    final context = this.context;
    final user = ref.read(authProvider).user;
    if (user == null) return;
    final parsedAge = int.tryParse(age.text);
    if (name.text.trim().isEmpty ||
        lastname.text.trim().isEmpty ||
        parsedAge == null ||
        parsedAge < 18) {
      ref.read(appMessengerProvider).show(context, context.l10n.pleaseCompleteNameAgeAndGender);
      return;
    }
    // `address` is omitted: the API keeps the stored value, so a profile edit
    // never overwrites the address book (managed on its own screen).
    await ref.read(authProvider.notifier).updateProfile({
      'name': name.text.trim(),
      'lastname': lastname.text.trim(),
      'age': parsedAge,
      'gender': _newGender ?? (user.gender.isEmpty ? 'Other' : user.gender),
      'profile_image': user.profileImage ?? '',
    });
    if (!context.mounted) return;
    setState(() => editing = false);
  }
}

@visibleForTesting
class ProfileInfoTile extends StatelessWidget {
  const ProfileInfoTile({super.key, required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(leading: Icon(icon), title: Text(label), subtitle: Text(value));
  }
}
