import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_profile_editor_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  bool _filled = false;

  @override
  void dispose() {
    _description.dispose();
    _logoUrl.dispose();
    _bannerUrl.dispose();
    _location.dispose();
    _shippingPolicy.dispose();
    _returnPolicy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sellerProfileEditorProvider);
    final profile = state.asData?.value;
    if (profile != null && !_filled) {
      _filled = true;
      _description.text = profile.description;
      _logoUrl.text = profile.logoUrl ?? '';
      _bannerUrl.text = profile.bannerUrl ?? '';
      _location.text = profile.location;
      _shippingPolicy.text = profile.shippingPolicy;
      _returnPolicy.text = profile.returnPolicy;
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/seller'),
        title: const Text('Storefront profile'),
      ),
      body: profile == null
          ? state.when(
              data: (_) => const SizedBox.shrink(),
              error: (error, _) => AppErrorState(
                message: friendlyError(error),
                onRetry: () => ref.invalidate(sellerProfileEditorProvider),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpace.lg),
                children: [
                  Text(
                    profile.shopName,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  AppSpace.gapSm,
                  Text(
                    'Keep the public information customers use to trust your '
                    'shop accurate and easy to understand.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  AppSpace.gapXl,
                  TextFormField(
                    controller: _description,
                    minLines: 4,
                    maxLines: 7,
                    maxLength: 1000,
                    decoration: const InputDecoration(
                      labelText: 'Shop description',
                      prefixIcon: Icon(Icons.storefront_outlined),
                      alignLabelWithHint: true,
                    ),
                  ),
                  AppSpace.gapMd,
                  TextFormField(
                    controller: _location,
                    maxLength: 120,
                    decoration: const InputDecoration(
                      labelText: 'Shop location',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  AppSpace.gapMd,
                  TextFormField(
                    controller: _logoUrl,
                    keyboardType: TextInputType.url,
                    maxLength: 2048,
                    decoration: const InputDecoration(
                      labelText: 'Logo HTTPS URL',
                      prefixIcon: Icon(Icons.account_circle_outlined),
                    ),
                    validator: _validateOptionalHttpsUrl,
                  ),
                  AppSpace.gapMd,
                  TextFormField(
                    controller: _bannerUrl,
                    keyboardType: TextInputType.url,
                    maxLength: 2048,
                    decoration: const InputDecoration(
                      labelText: 'Banner HTTPS URL',
                      prefixIcon: Icon(Icons.image_outlined),
                    ),
                    validator: _validateOptionalHttpsUrl,
                  ),
                  AppSpace.gapMd,
                  TextFormField(
                    controller: _shippingPolicy,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: 2000,
                    decoration: const InputDecoration(
                      labelText: 'Shipping policy',
                      prefixIcon: Icon(Icons.local_shipping_outlined),
                      alignLabelWithHint: true,
                    ),
                  ),
                  AppSpace.gapMd,
                  TextFormField(
                    controller: _returnPolicy,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: 2000,
                    decoration: const InputDecoration(
                      labelText: 'Return policy',
                      prefixIcon: Icon(Icons.assignment_return_outlined),
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (state.hasError) ...[
                    AppSpace.gapMd,
                    Text(
                      friendlyError(state.error!),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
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
                    label: const Text('Save storefront'),
                  ),
                ],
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
    if (!_formKey.currentState!.validate()) return;
    final saved = await ref.read(sellerProfileEditorProvider.notifier).save(
          SellerProfileDraft(
            description: _description.text,
            logoUrl: _logoUrl.text,
            bannerUrl: _bannerUrl.text,
            location: _location.text,
            shippingPolicy: _shippingPolicy.text,
            returnPolicy: _returnPolicy.text,
          ),
        );
    if (!mounted || !saved) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Storefront profile updated.')),
    );
  }
}
