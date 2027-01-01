import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SellerApplyScreen extends ConsumerStatefulWidget {
  const SellerApplyScreen({super.key});

  @override
  ConsumerState<SellerApplyScreen> createState() => _SellerApplyScreenState();
}

class _SellerApplyScreenState extends ConsumerState<SellerApplyScreen> {
  final shop = TextEditingController();
  final location = TextEditingController();
  final tax = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    shop.dispose();
    location.dispose();
    tax.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The API requires a verified email before a seller application.
    final verified = ref.watch(authProvider.select((auth) => auth.user?.emailVerified ?? false));
    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(onNothingToPop: () => const ProfileRoute().go(context)),
        title: Text(context.l10n.applyAsSeller),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (!verified) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Text(context.l10n.sellerApplyNeedsVerifiedEmail),
                      AppSpace.gapSm,
                      FilledButton.tonal(
                        key: AppWidgetKeys.sellerApplyVerifyEmailButton,
                        onPressed: () => const VerifyEmailRoute().push<void>(context),
                        child: Text(context.l10n.verifyEmailAction),
                      ),
                    ],
                  ),
                ),
              ),
              AppSpace.gapMd,
            ],
            TextField(
              controller: shop,
              textInputAction: .next,
              decoration: InputDecoration(labelText: context.l10n.shopName),
            ),
            AppSpace.gapMd,
            TextField(
              controller: location,
              textInputAction: .next,
              decoration: InputDecoration(labelText: context.l10n.shopLocation),
            ),
            AppSpace.gapMd,
            TextField(
              controller: tax,
              decoration: InputDecoration(labelText: context.l10n.taxPayerNumber),
            ),
            AppSpace.gapMd,
            Text(context.l10n.yourApplicationWillBeReviewedThis),
            AppSpace.gapLg,
            ElevatedButton(
              onPressed: !verified || _submitting ? null : _submit,
              child: Text(context.l10n.submit),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final context = this.context;
    setState(() => _submitting = true);
    try {
      await ref.read(authRepositoryProvider).applySeller(shop.text, location.text, tax.text);
      await ref.read(authProvider.notifier).refreshMe();
      if (!context.mounted) return;
      ref.read(appMessengerProvider).show(context, context.l10n.applicationSubmitted);
      const HomeRoute().go(context);
    } on Exception catch (error) {
      if (context.mounted) {
        ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
      }
    } finally {
      if (context.mounted) setState(() => _submitting = false);
    }
  }
}
