import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/privacy/presentation/providers/privacy_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Privacy & data: privacy-policy acceptance, marketing consent and the
/// personal-data download. Account deletion stays on the profile screen.
class PrivacySettingsScreen extends ConsumerStatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  ConsumerState<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends ConsumerState<PrivacySettingsScreen> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final consents = ref.watch(consentSettingsProvider);
    final exporting = ref.watch(personalDataExporterProvider.select((state) => state.isLoading));
    ref.listen(personalDataExporterProvider, (_, next) {
      if (!next.isLoading && next.hasError) _showMessage(context, l10n.exportDataFailed);
    });

    final Widget body;
    if (consents.value case final state?) {
      // A server requiring a newer policy than this app shows cannot accept
      // this app's text; the user has to update the app first.
      final appOutdated = state.policyVersion != privacyPolicyVersion;
      body = ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          AppInfoPanel(
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                Text(l10n.privacyPolicyTitle, style: theme.textTheme.titleMedium),
                AppSpace.gapSm,
                if (state.policyAccepted)
                  Text(l10n.privacyPolicyAccepted(state.policyVersion))
                else ...[
                  Text(
                    appOutdated ? l10n.privacyPolicyOutdated : l10n.privacyPolicyNeedsAcceptance,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  if (!appOutdated) ...[
                    AppSpace.gapSm,
                    FilledButton(
                      key: AppWidgetKeys.privacyAcceptPolicyButton,
                      onPressed: _saving ? null : _acceptPolicy,
                      child: Text(l10n.acceptPrivacyPolicy),
                    ),
                  ],
                ],
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    key: AppWidgetKeys.privacyReadPolicyButton,
                    onPressed: () => const PrivacyPolicyRoute().push<void>(context),
                    child: Text(l10n.readPrivacyPolicy),
                  ),
                ),
              ],
            ),
          ),
          AppSpace.gapMd,
          AppInfoPanel(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
            // The tile paints ink on the nearest Material, which must sit
            // above the panel's decoration to stay visible.
            child: Material(
              type: .transparency,
              child: SwitchListTile(
                key: AppWidgetKeys.privacyMarketingSwitch,
                value: state.marketing,
                onChanged: _saving ? null : (enabled) => _setMarketing(enabled: enabled),
                title: Text(l10n.marketingConsentTitle),
                subtitle: Text(l10n.marketingConsentBody),
              ),
            ),
          ),
          AppSpace.gapMd,
          AppInfoPanel(
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                Text(l10n.exportDataTitle, style: theme.textTheme.titleMedium),
                AppSpace.gapSm,
                Text(l10n.exportDataBody),
                AppSpace.gapMd,
                Builder(
                  builder: (buttonContext) => OutlinedButton.icon(
                    key: AppWidgetKeys.privacyExportButton,
                    onPressed: exporting
                        ? null
                        : () => ref
                              .read(personalDataExporterProvider.notifier)
                              .exportAndShare(shareOriginForContext(buttonContext)),
                    icon: exporting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_outlined),
                    label: Text(l10n.exportDataTitle),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (consents.hasError) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            mainAxisSize: .min,
            children: [
              Text(l10n.privacySettingsLoadFailed, textAlign: .center),
              AppSpace.gapMd,
              OutlinedButton(
                onPressed: () => ref.invalidate(consentSettingsProvider),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      );
    } else {
      body = const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(onNothingToPop: () => const ProfileRoute().go(context)),
        title: Text(l10n.privacySettingsTitle),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: body),
        ),
      ),
    );
  }

  Future<void> _setMarketing({required bool enabled}) async {
    final saved = context.l10n.marketingConsentSaved;
    await _run(
      () => ref.read(consentSettingsProvider.notifier).setMarketing(enabled: enabled),
      success: saved,
    );
  }

  Future<void> _acceptPolicy() async {
    await _run(() => ref.read(consentSettingsProvider.notifier).acceptPolicy());
  }

  Future<void> _run(AsyncCallback action, {String? success}) async {
    final context = this.context;
    setState(() => _saving = true);
    try {
      await action();
      if (success != null && context.mounted) _showMessage(context, success);
    } on Exception catch (error) {
      if (context.mounted) _showMessage(context, friendlyError(error, context.l10n));
    } finally {
      if (context.mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(BuildContext context, String message) {
    ref.read(appMessengerProvider).show(context, message);
  }
}
