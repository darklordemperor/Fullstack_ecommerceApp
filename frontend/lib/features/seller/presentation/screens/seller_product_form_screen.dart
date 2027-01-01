import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/media/image_upload.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_category_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/product_details_fields.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/product_start_field.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/variant_photo_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

class SellerProductFormScreen extends ConsumerStatefulWidget {
  const SellerProductFormScreen({super.key, this.productId});

  final String? productId;

  @override
  ConsumerState<SellerProductFormScreen> createState() => _SellerProductFormScreenState();
}

class _SellerProductFormScreenState extends ConsumerState<SellerProductFormScreen> {
  final formKey = GlobalKey<FormState>();
  final picker = ImagePicker();
  final name = TextEditingController();
  final description = TextEditingController();
  final price = TextEditingController();
  final stock = TextEditingController();
  final images = <String>[];
  bool uploadingImage = false;
  final variants = <SellerVariantDraft>[];
  final details = ProductDetailsDraft();
  String category = 'Electronics';
  bool useVariants = false;
  bool filled = false;

  /// When a new product goes on sale; null is right away.
  DateTime? startsAt;

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    price.dispose();
    stock.dispose();
    details.dispose();
    for (final variant in variants) {
      variant.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final saving = ref.watch(
      sellerProductMutationProvider.select((state) => state.isSaving(widget.productId)),
    );
    final product = widget.productId == null
        ? null
        : ref.watch(ownProductProvider(widget.productId!));
    product?.whenData((p) {
      if (filled) return;
      filled = true;
      name.text = p.name;
      description.text = p.description;
      price.text = p.price == 0 ? '' : p.price.toStringAsFixed(2);
      stock.text = '${p.stock}';
      if (p.category.isNotEmpty) category = p.category;
      images
        ..clear()
        ..addAll(p.images);
      useVariants = p.variants.isNotEmpty;
      details.fill(p);
      variants
        ..clear()
        ..addAll([for (final variant in p.variants) SellerVariantDraft.fromModel(variant)]);
    });

    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(onNothingToPop: () => const SellerDashboardRoute().go(context)),
        title: Text(
          widget.productId == null ? context.l10n.createProductTitle : context.l10n.editProduct,
        ),
      ),
      body: switch (product) {
        AsyncValue(isLoading: true) => const Center(child: CircularProgressIndicator()),
        AsyncValue(:final error?) => AppErrorState(
          message: friendlyError(error, context.l10n),
          onRetry: () => ref.invalidate(ownProductProvider(widget.productId!)),
        ),
        _ => Form(
          key: formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                TextFormField(
                  controller: name,
                  decoration: InputDecoration(
                    labelText: context.l10n.productName,
                    prefixIcon: const Icon(Icons.sell_outlined),
                  ),
                  textInputAction: .next,
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? context.l10n.enterAProductName : null,
                ),
                AppSpace.gapMd,
                TextFormField(
                  controller: description,
                  minLines: 3,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: context.l10n.description,
                    prefixIcon: const Icon(Icons.description_outlined),
                  ),
                  validator: (value) => value == null || value.trim().length < 10
                      ? context.l10n.describeTheProductInAtLeast
                      : null,
                ),
                AppSpace.gapMd,
                TextFormField(
                  controller: price,
                  enabled: !useVariants,
                  keyboardType: const .numberWithOptions(decimal: true),
                  inputFormatters: [_PriceInputFormatter()],
                  decoration: InputDecoration(
                    labelText: context.l10n.price,
                    prefixText: '\u0E3F ',
                    prefixIcon: const Icon(Icons.payments_outlined),
                  ),
                  validator: (value) {
                    if (useVariants) return null;
                    final parsed = double.tryParse(value ?? '');
                    if (parsed == null || parsed <= 0) {
                      return context.l10n.enterAPriceGreaterThan0;
                    }
                    if (parsed > 1000000) {
                      return context.l10n.priceCannotBeOverMax;
                    }
                    return null;
                  },
                ),
                AppSpace.gapMd,
                TextFormField(
                  controller: stock,
                  enabled: !useVariants,
                  keyboardType: .number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  decoration: InputDecoration(
                    labelText: context.l10n.stockQuantity,
                    prefixIcon: const Icon(Icons.inventory_2_outlined),
                  ),
                  validator: (value) {
                    if (useVariants) return null;
                    final parsed = int.tryParse(value ?? '');
                    if (parsed == null) {
                      return context.l10n.enterAvailableStock;
                    }
                    if (parsed > 99) {
                      return context.l10n.stockCannotBeOver99;
                    }
                    return null;
                  },
                ),
                AppSpace.gapMd,
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    context.l10n.productVariantsTitle,
                    style: const TextStyle(fontWeight: .w900),
                  ),
                  subtitle: Text(context.l10n.variantsHelp),
                  value: useVariants,
                  onChanged: (value) {
                    setState(() {
                      useVariants = value;
                      if (value && variants.isEmpty) {
                        variants.add(.empty());
                      }
                    });
                  },
                ),
                if (useVariants) ...[
                  for (int i = 0; i < variants.length; i++) ...[
                    SellerVariantEditor(
                      index: i,
                      sku: variants[i].sku,
                      name: variants[i].name,
                      size: variants[i].size,
                      color: variants[i].color,
                      price: variants[i].price,
                      stock: variants[i].stock,
                      photos: images,
                      photo: variants[i].photo,
                      onPhoto: (photo) => setState(() => variants[i].photo = photo),
                      canRemove: variants.length > 1,
                      onRemove: () => setState(() {
                        variants.removeAt(i).dispose();
                      }),
                    ),
                    AppSpace.gapSm,
                  ],
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: variants.length >= 50
                          ? null
                          : () => setState(() => variants.add(.empty())),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(context.l10n.addVariant),
                    ),
                  ),
                  AppSpace.gapMd,
                ],
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: category,
                  items: [
                    // A category this list does not know stays as it is.
                    for (final c in {
                      for (final item in ref.watch(productCategoriesProvider)) item.code,
                      category,
                    })
                      DropdownMenuItem(value: c, child: Text(ref.categoryLabel(context, c))),
                  ],
                  onChanged: (v) => setState(() => category = v ?? category),
                  decoration: InputDecoration(
                    labelText: context.l10n.category,
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                ),
                AppSpace.gapLg,
                ProductDetailsFields(draft: details),
                const SizedBox(height: 18),
                Text(
                  context.l10n.productImages,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: .w700),
                ),
                AppSpace.gapSm,
                if (images.isEmpty)
                  AppEmptyState(
                    icon: Icons.add_photo_alternate_outlined,
                    title: context.l10n.addAtLeastOneImage,
                    message: context.l10n.chooseAProductPhotoFromYour,
                  )
                else
                  SizedBox(
                    height: 112,
                    child: ListView.separated(
                      scrollDirection: .horizontal,
                      itemCount: images.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => Stack(
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.all(.circular(8)),
                            child: AppProductImage(image: images[i], width: 112, height: 112),
                          ),
                          Positioned(
                            right: 4,
                            top: 4,
                            child: IconButton.filledTonal(
                              tooltip: context.l10n.remove,
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(() {
                                final removed = images.removeAt(i);
                                for (final variant in variants) {
                                  if (variant.photo == removed) variant.photo = null;
                                }
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (uploadingImage) ...[
                  AppSpace.gapSm,
                  const LinearProgressIndicator(),
                  AppSpace.gapSm,
                  Text(context.l10n.imageUploading),
                ],
                AppSpace.gapMd,
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: uploadingImage ? null : () => pickImage(.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(context.l10n.gallery),
                      ),
                    ),
                    AppSpace.gapMd,
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: uploadingImage ? null : () => pickImage(.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(context.l10n.camera),
                      ),
                    ),
                  ],
                ),
                if (widget.productId == null) ...[
                  AppSpace.gapLg,
                  ProductStartField(
                    startsAt: startsAt,
                    onChanged: (start) => setState(() => startsAt = start),
                  ),
                ],
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: saving || uploadingImage ? null : save,
                  child: Text(saving ? context.l10n.saving : context.l10n.saveProduct),
                ),
              ],
            ),
          ),
        ),
      },
    );
  }

  Future<void> pickImage(ImageSource source) async {
    final context = this.context;
    if (!await ensureImagePermission(context, source)) return;
    final picked = await picker.pickImage(source: source, imageQuality: 78, maxWidth: 1200);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!context.mounted) return;
    final messenger = ref.read(appMessengerProvider).of(context);
    final l10n = context.l10n;
    final failed = l10n.imageUploadFailed;
    setState(() => uploadingImage = true);
    try {
      // Photos are uploaded as files right away; the product keeps only
      // their references.
      final uploaded = await ref
          .read(imageUploadRepositoryProvider)
          .uploadProductImage(bytes, picked.name.isEmpty ? 'product.jpg' : picked.name);
      if (context.mounted) setState(() => images.add(uploaded.url));
    } on DioException catch (error) {
      messenger.show(friendlyError(error, l10n));
    } on Exception {
      messenger.show(failed);
    } finally {
      if (context.mounted) setState(() => uploadingImage = false);
    }
  }

  Future<void> save() async {
    final context = this.context;
    if (!formKey.currentState!.validate()) return;
    if (useVariants && variants.isEmpty) {
      ref.read(appMessengerProvider).show(context, 'Add at least one product variant.');
      return;
    }
    if (useVariants) {
      final skus = <String>{};
      for (final variant in variants) {
        final sku = variant.sku.text.trim().toUpperCase();
        if (!skus.add(sku)) {
          ref.read(appMessengerProvider).show(context, 'Variant SKUs must be unique.');
          return;
        }
      }
    }
    if (images.isEmpty) {
      ref.read(appMessengerProvider).show(context, context.l10n.addAtLeastOneProductImage);
      return;
    }

    if (startsAt case final start? when !start.isAfter(DateTimeX.nowLocal())) {
      ref.read(appMessengerProvider).show(context, context.l10n.productStartPassed);
      return;
    }

    final body = {
      'publish_at': ?startsAt?.toUtc().toIso8601String(),
      'name': name.text.trim(),
      'description': description.text.trim(),
      'price': useVariants ? 0 : double.parse(price.text),
      'stock': useVariants ? 0 : int.parse(stock.text),
      'category': category,
      'images': images,
      'variants': useVariants
          ? variants.map((variant) => variant.toJson()).toList()
          : const <Map<String, dynamic>>[],
      ...details.toJson(),
    };
    try {
      final saved = await ref
          .read(sellerProductMutationProvider.notifier)
          .save(productId: widget.productId, body: body);
      if (!saved) {
        final error = ref.read(sellerProductMutationProvider).error;
        if (error is Exception) throw error;
        if (error is Error) throw error;
        throw StateError(error == null ? 'Unable to save product' : error.toString());
      }
      if (context.mounted) goBack(context, fallback: const SellerDashboardRoute());
    } on DioException catch (error) {
      if (context.mounted) {
        final responseData = error.response?.data;
        final responseError = responseData is Map<String, dynamic>
            ? responseData['error'] as Object?
            : null;
        final message = responseError == null
            ? context.l10n.unableToSaveProductPleaseCheck
            : responseError.toString();
        ref.read(appMessengerProvider).show(context, message);
      }
    } catch (error) {
      if (context.mounted) {
        ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
      }
    }
  }
}

class SellerVariantDraft {
  SellerVariantDraft({
    required this.id,
    required String sku,
    required String name,
    required String size,
    required String color,
    required double? price,
    required int? stock,
    required this.active,
    this.photo,
  }) : sku = TextEditingController(text: sku),
       name = TextEditingController(text: name),
       size = TextEditingController(text: size),
       color = TextEditingController(text: color),
       price = TextEditingController(text: price == null ? '' : price.toStringAsFixed(2)),
       stock = TextEditingController(text: stock == null ? '' : stock.toString());

  factory SellerVariantDraft.empty() => SellerVariantDraft(
    id: '',
    sku: '',
    name: '',
    size: '',
    color: '',
    price: null,
    stock: 0,
    active: true,
  );

  factory SellerVariantDraft.fromModel(ProductVariantModel model) => SellerVariantDraft(
    id: model.id,
    sku: model.sku,
    name: model.name,
    size: model.options['size'] ?? '',
    color: model.options['color'] ?? '',
    price: model.price,
    stock: model.stock,
    active: model.active,
    photo: model.image,
  );

  final String id;
  final TextEditingController sku;
  final TextEditingController name;
  final TextEditingController size;
  final TextEditingController color;
  final TextEditingController price;
  final TextEditingController stock;
  bool active;

  /// The one of the product's photos that shows this variant.
  String? photo;

  Map<String, dynamic> toJson() => {
    if (id.isNotEmpty) 'id': id,
    'sku': sku.text.trim().toUpperCase(),
    'name': name.text.trim(),
    'options': {
      if (size.text.trim().isNotEmpty) 'size': size.text.trim(),
      if (color.text.trim().isNotEmpty) 'color': color.text.trim(),
    },
    'price': double.parse(price.text),
    'stock': int.parse(stock.text),
    'active': active,
    'image': photo ?? '',
  };

  void dispose() {
    sku.dispose();
    name.dispose();
    size.dispose();
    color.dispose();
    price.dispose();
    stock.dispose();
  }
}

@visibleForTesting
class SellerVariantEditor extends StatelessWidget {
  const SellerVariantEditor({
    super.key,
    required this.index,
    required this.sku,
    required this.name,
    required this.size,
    required this.color,
    required this.price,
    required this.stock,
    required this.photos,
    required this.photo,
    required this.onPhoto,
    required this.canRemove,
    required this.onRemove,
  });

  final int index;
  final TextEditingController sku;
  final TextEditingController name;
  final TextEditingController size;
  final TextEditingController color;
  final TextEditingController price;
  final TextEditingController stock;
  final List<String> photos;
  final String? photo;
  final ValueChanged<String?> onPhoto;
  final bool canRemove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.variantNumber(index + 1),
                    style: const TextStyle(fontWeight: .w900),
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.removeVariant,
                  onPressed: canRemove ? onRemove : null,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 220,
                  child: TextFormField(
                    controller: sku,
                    textCapitalization: .characters,
                    maxLength: 64,
                    decoration: InputDecoration(labelText: context.l10n.skuLabel),
                    validator: _requiredVariantField,
                  ),
                ),
                SizedBox(
                  width: 280,
                  child: TextFormField(
                    controller: name,
                    maxLength: 120,
                    decoration: InputDecoration(labelText: context.l10n.optionNameLabel),
                    validator: _requiredVariantField,
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextFormField(
                    controller: size,
                    decoration: InputDecoration(labelText: context.l10n.sizeOptionalLabel),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextFormField(
                    controller: color,
                    decoration: InputDecoration(labelText: context.l10n.colorOptionalLabel),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextFormField(
                    controller: price,
                    keyboardType: const .numberWithOptions(decimal: true),
                    inputFormatters: [_PriceInputFormatter()],
                    decoration: InputDecoration(
                      labelText: context.l10n.price,
                      prefixText: '\u0E3F ',
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(value ?? '');
                      return parsed == null || parsed <= 0 ? 'Enter a price greater than 0.' : null;
                    },
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextFormField(
                    controller: stock,
                    keyboardType: .number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(7),
                    ],
                    decoration: InputDecoration(labelText: context.l10n.stock),
                    validator: (value) {
                      final parsed = int.tryParse(value ?? '');
                      return parsed == null || parsed < 0 || parsed > 1000000
                          ? 'Enter stock from 0 to 1,000,000.'
                          : null;
                    },
                  ),
                ),
              ],
            ),
            AppSpace.gapMd,
            VariantPhotoPicker(photos: photos, selected: photo, onChanged: onPhoto),
          ],
        ),
      ),
    );
  }
}

String? _requiredVariantField(String? value) =>
    value == null || value.trim().isEmpty ? 'Required' : null;

class _PriceInputFormatter extends TextInputFormatter {
  static final _notPriceChars = RegExp(r'[^0-9.]');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text.replaceAll(_notPriceChars, '');
    if (text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    final dotIndex = text.indexOf('.');
    String whole = dotIndex == -1 ? text : text.substring(0, dotIndex);
    String decimal = dotIndex == -1 ? '' : text.substring(dotIndex + 1);

    whole = whole.length > 7 ? whole.substring(0, 7) : whole;
    decimal = decimal.replaceAll('.', '');
    decimal = decimal.length > 2 ? decimal.substring(0, 2) : decimal;

    final nextText = dotIndex == -1 ? whole : '$whole.$decimal';
    return TextEditingValue(
      text: nextText,
      selection: .collapsed(offset: nextText.length),
    );
  }
}
