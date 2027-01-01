import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/responsive.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/signed_in_device.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/signed_in_devices_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Where the account is signed in (`/devices`), with a way to sign out one
/// device or all the others.
class SignedInDevicesScreen extends ConsumerStatefulWidget {
  const SignedInDevicesScreen({super.key});

  @override
  ConsumerState<SignedInDevicesScreen> createState() => _SignedInDevicesScreenState();
}

class _SignedInDevicesScreenState extends ConsumerState<SignedInDevicesScreen> {
  bool _busy = false;

  Future<void> _signOut(String question, Future<Object?> Function(SignedInDevices) change) async {
    final context = this.context;
    final confirmed = await showDialog<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'confirm-device-sign-out'),
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(question),
        content: Text(context.l10n.devicesSignOutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            key: AppWidgetKeys.deviceSignOutConfirm,
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.devicesSignOut),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!context.mounted) return;
    setState(() => _busy = true);
    final error = await change(ref.read(signedInDevicesProvider.notifier));
    if (!context.mounted) return;
    setState(() => _busy = false);
    final l10n = context.l10n;
    ref
        .read(appMessengerProvider)
        .show(context, error == null ? l10n.devicesSignedOut : friendlyError(error, l10n));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.devicesTitle)),
      body: ResponsiveCenter(
        child: ref
            .watch(signedInDevicesProvider)
            .when(
              loading: () => const AppSkeletonList(),
              error: (error, _) => AppErrorState(
                message: friendlyError(error, l10n),
                onRetry: () => ref.invalidate(signedInDevicesProvider),
              ),
              data: (devices) => RefreshIndicator(
                onRefresh: () => ref.refresh(signedInDevicesProvider.future),
                child: AppSectionedList(
                  padding: const EdgeInsets.all(AppSpace.md),
                  leading: [Text(l10n.devicesHelp), AppSpace.gapSm],
                  itemCount: devices.length,
                  itemBuilder: (context, index) {
                    final device = devices[index];
                    return SignedInDeviceCard(
                      key: ValueKey(device.id),
                      device: device,
                      onSignOut: _busy || device.current
                          ? null
                          : () => _signOut(
                              l10n.devicesSignOutOne(device.nameOr(l10n.deviceUnknown)),
                              (devices) => devices.signOut(device.id),
                            ),
                    );
                  },
                  trailing: [
                    AppSpace.gapMd,
                    if (devices.length > 1)
                      OutlinedButton(
                        key: AppWidgetKeys.devicesSignOutOthers,
                        onPressed: _busy
                            ? null
                            : () => _signOut(
                                l10n.devicesSignOutOthersConfirm,
                                (devices) => devices.signOutOthers(),
                              ),
                        child: Text(l10n.devicesSignOutOthers),
                      ),
                    TextButton(
                      onPressed: () => const ChangePasswordRoute().push<void>(context),
                      child: Text(l10n.changePasswordTitle),
                    ),
                  ],
                ),
              ),
            ),
      ),
    );
  }
}

extension on SignedInDevice {
  String nameOr(String unknown) => name.isEmpty ? unknown : name;
}

/// One device: its name, when it was used, and its sign-out button.
@visibleForTesting
class SignedInDeviceCard extends StatelessWidget {
  const SignedInDeviceCard({super.key, required this.device, required this.onSignOut});

  final SignedInDevice device;

  /// Null for this device and while another change runs.
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final language = Localizations.localeOf(context).toLanguageTag();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          crossAxisAlignment: .start,
          children: [
            Icon(Icons.devices_outlined, color: colors.primary),
            AppSpace.gapMd,
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    device.nameOr(l10n.deviceUnknown),
                    style: text.titleSmall?.copyWith(fontWeight: .w800),
                  ),
                  if (device.current)
                    Text(l10n.deviceThisOne, style: TextStyle(color: colors.primary))
                  else
                    Text(l10n.deviceLastUsed(device.lastUsedAt.mediumDateTime24(language))),
                  Text(l10n.deviceSignedIn(device.signedInAt.mediumDateTime24(language))),
                  if (!device.current)
                    TextButton(
                      key: AppWidgetKeys.deviceSignOut(device.id),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        alignment: Alignment.centerLeft,
                      ),
                      onPressed: onSignOut,
                      child: Text(l10n.devicesSignOut),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
