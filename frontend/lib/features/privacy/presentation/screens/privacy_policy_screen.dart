import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:material_ui/material_ui.dart';

/// The privacy policy for [privacyPolicyVersion]. Reachable with or without a
/// session (from registration and from Privacy & data).
///
/// The text is a draft written for this project, not legal advice: the
/// operator must replace it with a reviewed policy before release.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final sections = [
      (l10n.privacyPolicyCollectTitle, l10n.privacyPolicyCollectBody),
      (l10n.privacyPolicyUseTitle, l10n.privacyPolicyUseBody),
      (l10n.privacyPolicyShareTitle, l10n.privacyPolicyShareBody),
      (l10n.privacyPolicyRightsTitle, l10n.privacyPolicyRightsBody),
    ];
    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(onNothingToPop: () => const LoginRoute().go(context)),
        title: Text(l10n.privacyPolicyTitle),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: AppSectionedList(
              padding: const EdgeInsets.all(AppSpace.lg),
              leading: [
                Text(
                  l10n.privacyPolicyVersionLabel(privacyPolicyVersion),
                  style: theme.textTheme.labelLarge,
                ),
                AppSpace.gapSm,
                Text(
                  l10n.privacyPolicyDraftNotice,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                ),
              ],
              itemCount: sections.length,
              itemBuilder: (context, index) {
                final (title, body) = sections[index];
                return Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    AppSpace.gapLg,
                    Text(title, style: theme.textTheme.titleMedium),
                    AppSpace.gapSm,
                    Text(body),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
