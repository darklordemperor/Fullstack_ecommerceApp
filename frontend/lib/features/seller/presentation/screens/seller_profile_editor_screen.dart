import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_profile_editor_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/delivery_times_fields.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_days_off.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_holiday_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class SellerProfileEditorScreen extends ConsumerStatefulWidget {
  const SellerProfileEditorScreen({super.key});

  @override
  ConsumerState<SellerProfileEditorScreen> createState() => _SellerProfileEditorScreenState();
}

class _SellerProfileEditorScreenState extends ConsumerState<SellerProfileEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _logoUrl = TextEditingController();
  final _bannerUrl = TextEditingController();
  final _location = TextEditingController();
  final _shippingPolicy = TextEditingController();
  final _returnPolicy = TextEditingController();
  final _shippingFee = TextEditingController();
  final _freeShippingMin = TextEditingController();
  final _packingDays = TextEditingController();
  final _deliveryMin = TextEditingController();
  final _deliveryMax = TextEditingController();
  ShopDaysOffModel _daysOff = const .new();
  bool _filled = false;

  @override
  void dispose() {
    _description.dispose();
    _logoUrl.dispose();
    _bannerUrl.dispose();
    _location.dispose();
    _shippingPolicy.dispose();
    _returnPolicy.dispose();
    _shippingFee.dispose();
    _freeShippingMin.dispose();
    _packingDays.dispose();
    _deliveryMin.dispose();
    _deliveryMax.dispose();
    super.dispose();
  }

  void _fill(SellerProfileModel profile) {
    _filled = true;
    _daysOff = profile.daysOff;
    _description.text = profile.description;
    _logoUrl.text = profile.logoUrl ?? '';
    _bannerUrl.text = profile.bannerUrl ?? '';
    _location.text = profile.location;
    _shippingPolicy.text = profile.shippingPolicy;
    _returnPolicy.text = profile.returnPolicy;
    _shippingFee.text = _bahtText(profile.shippingFeeSatang);
    _freeShippingMin.text = _bahtText(profile.freeShippingMinSatang);
    final times = profile.deliveryTimes;
    if (!times.isSet) return;
    _packingDays.text = '${times.packingDays}';
    _deliveryMin.text = '${times.minDays}';
    _deliveryMax.text = '${times.maxDays}';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sellerProfileEditorProvider);
    final profile = state.asData?.value;
    if (profile != null && !_filled) _fill(profile);

    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(onNothingToPop: () => const SellerDashboardRoute().go(context)),
        title: Text(context.l10n.storefrontProfile),
      ),
      body: profile == null
          ? state.when(
              data: (_) => const SizedBox.shrink(),
              error: (error, _) => AppErrorState(
                message: friendlyError(error, context.l10n),
                onRetry: () => ref.invalidate(sellerProfileEditorProvider),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
            )
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.lg),
                child: Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    Text(
                      profile.shopName,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: .w800),
                    ),
                    AppSpace.gapSm,
                    Text(
                      context.l10n.shopProfileIntro,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    AppSpace.gapXl,
                    ShopHolidaySection(profile: profile),
                    AppSpace.gapXl,
                    TextFormField(
                      controller: _description,
                      minLines: 4,
                      maxLines: 7,
                      maxLength: 1000,
                      decoration: InputDecoration(
                        labelText: context.l10n.shopDescriptionLabel,
                        prefixIcon: const Icon(Icons.storefront_outlined),
                        alignLabelWithHint: true,
                      ),
                    ),
                    AppSpace.gapMd,
                    TextFormField(
                      controller: _location,
                      maxLength: 120,
                      decoration: InputDecoration(
                        labelText: context.l10n.shopLocationLabel,
                        prefixIcon: const Icon(Icons.location_on_outlined),
                      ),
                    ),
                    AppSpace.gapMd,
                    TextFormField(
                      controller: _logoUrl,
                      keyboardType: .url,
                      maxLength: 2048,
                      decoration: InputDecoration(
                        labelText: context.l10n.logoUrlLabel,
                        prefixIcon: const Icon(Icons.account_circle_outlined),
                      ),
                      validator: _validateOptionalHttpsUrl,
                    ),
                    AppSpace.gapMd,
                    TextFormField(
                      controller: _bannerUrl,
                      keyboardType: .url,
                      maxLength: 2048,
                      decoration: InputDecoration(
                        labelText: context.l10n.bannerUrlLabel,
                        prefixIcon: const Icon(Icons.image_outlined),
                      ),
                      validator: _validateOptionalHttpsUrl,
                    ),
                    AppSpace.gapMd,
                    TextFormField(
                      controller: _shippingPolicy,
                      minLines: 4,
                      maxLines: 8,
                      maxLength: 2000,
                      decoration: InputDecoration(
                        labelText: context.l10n.shippingPolicyLabel,
                        prefixIcon: const Icon(Icons.local_shipping_outlined),
                        alignLabelWithHint: true,
                      ),
                    ),
                    AppSpace.gapMd,
                    TextFormField(
                      controller: _returnPolicy,
                      minLines: 4,
                      maxLines: 8,
                      maxLength: 2000,
                      decoration: InputDecoration(
                        labelText: context.l10n.returnPolicyLabel,
                        prefixIcon: const Icon(Icons.assignment_return_outlined),
                        alignLabelWithHint: true,
                      ),
                    ),
                    AppSpace.gapMd,
                    TextFormField(
                      key: AppWidgetKeys.sellerShippingFeeField,
                      controller: _shippingFee,
                      keyboardType: const .numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: context.l10n.shippingFeeField,
                        helperText: context.l10n.shippingFeeHelp,
                        helperMaxLines: 3,
                        prefixIcon: const Icon(Icons.local_shipping_outlined),
                      ),
                      validator: (value) => _satangOrNull(value, maxSatang: 100000) == null
                          ? context.l10n.shippingFeeInvalid
                          : null,
                    ),
                    AppSpace.gapMd,
                    TextFormField(
                      key: AppWidgetKeys.sellerFreeShippingField,
                      controller: _freeShippingMin,
                      keyboardType: const .numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: context.l10n.freeShippingMinField,
                        helperText: context.l10n.freeShippingMinHelp,
                        helperMaxLines: 3,
                        prefixIcon: const Icon(Icons.redeem_outlined),
                      ),
                      validator: (value) => _satangOrNull(value, maxSatang: 100000000) == null
                          ? context.l10n.freeShippingMinInvalid
                          : null,
                    ),
                    AppSpace.gapXl,
                    DeliveryTimesFields(
                      packing: _packingDays,
                      shortest: _deliveryMin,
                      longest: _deliveryMax,
                    ),
                    AppSpace.gapXl,
                    ShopDaysOffFields(
                      daysOff: _daysOff,
                      onChanged: (daysOff) => setState(() => _daysOff = daysOff),
                    ),
                    if (state.hasError) ...[
                      AppSpace.gapMd,
                      Text(
                        friendlyError(state.error!, context.l10n),
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ],
                    AppSpace.gapLg,
                    FilledButton.icon(
                      onPressed: state.isLoading ? null : _save,
                      icon: state.isLoading
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(context.l10n.saveStorefront),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  String? _validateOptionalHttpsUrl(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'Use a complete HTTPS URL.';
    }
    return null;
  }

  Future<void> _save() async {
    final context = this.context;
    if (!_formKey.currentState!.validate()) return;
    final saved = await ref
        .read(sellerProfileEditorProvider.notifier)
        .save(
          SellerProfileDraft(
            description: _description.text,
            logoUrl: _logoUrl.text,
            bannerUrl: _bannerUrl.text,
            location: _location.text,
            shippingPolicy: _shippingPolicy.text,
            returnPolicy: _returnPolicy.text,
            shippingFeeSatang: _satangOrNull(_shippingFee.text, maxSatang: 100000) ?? 0,
            freeShippingMinSatang: _satangOrNull(_freeShippingMin.text, maxSatang: 100000000) ?? 0,
            deliveryTimes: DeliveryTimesFields.read(_packingDays, _deliveryMin, _deliveryMax),
            daysOff: _daysOff,
          ),
        );
    if (!context.mounted) return;
    if (!saved) return;
    ref.read(appMessengerProvider).show(context, 'Storefront profile updated.');
  }
}

/// Formats satang as a plain baht amount for editing ("" for zero).
String _bahtText(int satang) {
  if (satang == 0) return '';
  return satang % 100 == 0 ? '${satang ~/ 100}' : (satang / 100).toStringAsFixed(2);
}

/// Parses a baht amount with at most two decimals into satang within
/// [0, maxSatang]; an empty field means zero. Returns null when invalid.
int? _satangOrNull(String? text, {required int maxSatang}) {
  final raw = (text ?? '').trim().replaceAll(',', '');
  if (raw.isEmpty) return 0;
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(raw)) return null;
  final satang = (double.parse(raw) * 100).round();
  return satang > maxSatang ? null : satang;
}
