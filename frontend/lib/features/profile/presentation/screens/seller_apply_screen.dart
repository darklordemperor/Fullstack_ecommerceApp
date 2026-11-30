import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
        leading: const AppBackButton(fallback: '/profile'),
        title: Text(tr(ref, 'Apply as Seller', 'สมัครเป็นผู้ขาย')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.lg),
        children: [
          if (!verified) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: tr(ref, 'Shop Name', 'ชื่อร้าน')),
          ),
          AppSpace.gapMd,
          TextField(
            controller: location,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: tr(ref, 'Shop Location', 'ที่ตั้งร้าน'),
            ),
          ),
          AppSpace.gapMd,
          TextField(
            controller: tax,
            decoration: InputDecoration(
              labelText: tr(ref, 'Tax Payer Number', 'เลขประจำตัวผู้เสียภาษี'),
            ),
          ),
          AppSpace.gapMd,
          Text(
            tr(
              ref,
              'Your application will be reviewed. This is for verification purposes.',
              'ใบสมัครของคุณจะถูกตรวจสอบเพื่อยืนยันข้อมูลผู้ขาย',
            ),
          ),
          AppSpace.gapLg,
          ElevatedButton(
            onPressed: !verified || _submitting ? null : _submit,
            child: Text(tr(ref, 'Submit', 'ส่งข้อมูล')),
          ),
        ],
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr(ref, 'Application submitted', 'ส่งใบสมัครแล้ว'))),
      );
      context.go('/home');
    } on Exception catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    } finally {
      if (context.mounted) setState(() => _submitting = false);
    }
  }
}
