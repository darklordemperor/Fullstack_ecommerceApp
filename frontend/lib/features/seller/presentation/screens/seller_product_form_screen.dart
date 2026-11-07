import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/product_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_product_mutation_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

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
  final variants = <_VariantDraft>[];
  String category = 'Electronics';
  bool useVariants = false;
  bool filled = false;

  static const categories = [
    'Electronics',
    'Fashion',
    'Food',
    'Sports',
    'Beauty',
  ];

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    price.dispose();
    stock.dispose();
    for (final variant in variants) {
      variant.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mutation = ref.watch(sellerProductMutationProvider);
    final saving = mutation.isSaving(widget.productId);
    final product =
        widget.productId == null ? null : ref.watch(productDetailProvider(widget.productId!));
    product?.whenData((p) {
      if (filled) return;
      filled = true;
      name.text = p.name;
      description.text = p.description;
      price.text = p.price == 0 ? '' : p.price.toStringAsFixed(2);
      stock.text = '${p.stock}';
      category = categories.contains(p.category) ? p.category : categories.first;
      images
        ..clear()
        ..addAll(p.images);
      useVariants = p.variants.isNotEmpty;
      variants
        ..clear()
        ..addAll(p.variants.map(_VariantDraft.fromModel));
    });

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/seller'),
        title: Text(
          widget.productId == null
              ? tr(ref, 'Create Product', 'สร้างสินค้า')
              : tr(ref, 'Edit Product', 'แก้ไขสินค้า'),
        ),
      ),
      body: product?.isLoading == true
          ? const Center(child: CircularProgressIndicator())
          : product?.hasError == true
              ? AppErrorState(
                  message: friendlyError(product!.error!),
                  onRetry: () => ref.invalidate(productDetailProvider(widget.productId!)),
                )
              : Form(
                  key: formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpace.lg),
                    children: [
                      TextFormField(
                        controller: name,
                        decoration: InputDecoration(
                          labelText: tr(ref, 'Product name', 'ชื่อสินค้า'),
                          prefixIcon: const Icon(Icons.sell_outlined),
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (value) => value == null || value.trim().isEmpty
                            ? tr(
                                ref,
                                'Enter a product name.',
                                'กรุณากรอกชื่อสินค้า',
                              )
                            : null,
                      ),
                      AppSpace.gapMd,
                      TextFormField(
                        controller: description,
                        minLines: 3,
                        maxLines: 5,
                        decoration: InputDecoration(
                          labelText: tr(ref, 'Description', 'รายละเอียด'),
                          prefixIcon: const Icon(Icons.description_outlined),
                        ),
                        validator: (value) => value == null || value.trim().length < 10
                            ? tr(
                                ref,
                                'Describe the product in at least 10 characters.',
                                'กรุณาอธิบายสินค้าอย่างน้อย 10 ตัวอักษร',
                              )
                            : null,
                      ),
                      AppSpace.gapMd,
                      TextFormField(
                        controller: price,
                        enabled: !useVariants,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          _PriceInputFormatter(),
                        ],
                        decoration: InputDecoration(
                          labelText: tr(ref, 'Price', 'ราคา'),
                          prefixText: '\u0E3F ',
                          prefixIcon: const Icon(Icons.payments_outlined),
                        ),
                        validator: (value) {
                          if (useVariants) return null;
                          final parsed = double.tryParse(value ?? '');
                          if (parsed == null || parsed <= 0) {
                            return tr(
                              ref,
                              'Enter a price greater than 0.',
                              'กรุณากรอกราคามากกว่า 0',
                            );
                          }
                          if (parsed > 1000000) {
                            return tr(
                              ref,
                              'Price cannot be over \u0E3F1,000,000.',
                              'ราคาต้องไม่เกิน \u0E3F1,000,000',
                            );
                          }
                          return null;
                        },
                      ),
                      AppSpace.gapMd,
                      TextFormField(
                        controller: stock,
                        enabled: !useVariants,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(2),
                        ],
                        decoration: InputDecoration(
                          labelText: tr(ref, 'Stock quantity', 'จำนวนคงเหลือ'),
                          prefixIcon: const Icon(Icons.inventory_2_outlined),
                        ),
                        validator: (value) {
                          if (useVariants) return null;
                          final parsed = int.tryParse(value ?? '');
                          if (parsed == null) {
                            return tr(
                              ref,
                              'Enter available stock.',
                              'กรุณากรอกจำนวนคงเหลือ',
                            );
                          }
                          if (parsed > 99) {
                            return tr(
                              ref,
                              'Stock cannot be over 99.',
                              'จำนวนคงเหลือต้องไม่เกิน 99',
                            );
                          }
                          return null;
                        },
                      ),
                      AppSpace.gapMd,
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Product variants',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        subtitle: const Text(
                          'Use separate SKU, size/color, price, and stock.',
                        ),
                        value: useVariants,
                        onChanged: (value) {
                          setState(() {
                            useVariants = value;
                            if (value && variants.isEmpty) {
                              variants.add(_VariantDraft.empty());
                            }
                          });
                        },
                      ),
                      if (useVariants) ...[
                        for (var i = 0; i < variants.length; i++) ...[
                          _VariantEditor(
                            index: i,
                            draft: variants[i],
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
                                : () => setState(
                                      () => variants.add(_VariantDraft.empty()),
                                    ),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Add variant'),
                          ),
                        ),
                        AppSpace.gapMd,
                      ],
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: category,
                        items: categories
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(categoryLabel(ref, c)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => category = v ?? category),
                        decoration: InputDecoration(
                          labelText: tr(ref, 'Category', 'หมวดหมู่'),
                          prefixIcon: const Icon(Icons.category_outlined),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        tr(ref, 'Product images', 'รูปสินค้า'),
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      AppSpace.gapSm,
                      if (images.isEmpty)
                        AppEmptyState(
                          icon: Icons.add_photo_alternate_outlined,
                          title: tr(
                            ref,
                            'Add at least one image',
                            'เพิ่มรูปสินค้าอย่างน้อย 1 รูป',
                          ),
                          message: tr(
                            ref,
                            'Choose a product photo from your gallery or take one with the camera.',
                            'เลือกรูปจากแกลเลอรีหรือถ่ายด้วยกล้อง',
                          ),
                        )
                      else
                        SizedBox(
                          height: 112,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: images.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 10),
                            itemBuilder: (_, i) => Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: AppProductImage(
                                    image: images[i],
                                    width: 112,
                                    height: 112,
                                  ),
                                ),
                                Positioned(
                                  right: 4,
                                  top: 4,
                                  child: IconButton.filledTonal(
                                    icon: const Icon(Icons.close),
                                    onPressed: () => setState(() => images.removeAt(i)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      AppSpace.gapMd,
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => pickImage(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_outlined),
                              label: Text(tr(ref, 'Gallery', 'แกลเลอรี')),
                            ),
                          ),
                          AppSpace.gapMd,
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => pickImage(ImageSource.camera),
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: Text(tr(ref, 'Camera', 'กล้อง')),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: saving ? null : save,
                        child: Text(
                          saving
                              ? tr(ref, 'Saving...', 'กำลังบันทึก...')
                              : tr(ref, 'Save product', 'บันทึกสินค้า'),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Future<void> pickImage(ImageSource source) async {
    if (!await ensureImagePermission(context, source)) return;
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 78,
      maxWidth: 1200,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      images.add('data:image/jpeg;base64,${base64Encode(bytes)}');
    });
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    if (useVariants && variants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one product variant.')),
      );
      return;
    }
    if (useVariants) {
      final skus = <String>{};
      for (final variant in variants) {
        final sku = variant.sku.text.trim().toUpperCase();
        if (!skus.add(sku)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Variant SKUs must be unique.')),
          );
          return;
        }
      }
    }
    if (images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              ref,
              'Add at least one product image.',
              'กรุณาเพิ่มรูปสินค้าอย่างน้อย 1 รูป',
            ),
          ),
        ),
      );
      return;
    }

    final body = {
      'name': name.text.trim(),
      'description': description.text.trim(),
      'price': useVariants ? 0 : double.parse(price.text),
      'stock': useVariants ? 0 : int.parse(stock.text),
      'category': category,
      'images': images,
      'variants': useVariants
          ? variants.map((variant) => variant.toRequest()).toList()
          : const <Map<String, dynamic>>[],
    };
    try {
      final saved = await ref.read(sellerProductMutationProvider.notifier).save(
            productId: widget.productId,
            body: body,
          );
      if (!saved) {
        final error = ref.read(sellerProductMutationProvider).error;
        if (error is Exception) throw error;
        if (error is Error) throw error;
        throw StateError(error?.toString() ?? 'Unable to save product');
      }
      if (mounted) goBack(context, fallback: '/seller');
    } on DioException catch (error) {
      if (mounted) {
        final responseData = error.response?.data;
        final responseError =
            responseData is Map<String, dynamic> ? responseData['error'] as Object? : null;
        final message = responseError?.toString() ??
            tr(
              ref,
              'Unable to save product. Please check the product details.',
              'ไม่สามารถบันทึกสินค้าได้ กรุณาตรวจสอบข้อมูลสินค้า',
            );
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      }
    }
  }
}

class _VariantDraft {
  _VariantDraft({
    required this.id,
    required String sku,
    required String name,
    required String size,
    required String color,
    required double? price,
    required int? stock,
    required this.active,
  })  : sku = TextEditingController(text: sku),
        name = TextEditingController(text: name),
        size = TextEditingController(text: size),
        color = TextEditingController(text: color),
        price = TextEditingController(
          text: price == null ? '' : price.toStringAsFixed(2),
        ),
        stock = TextEditingController(text: stock?.toString() ?? '');

  factory _VariantDraft.empty() => _VariantDraft(
        id: '',
        sku: '',
        name: '',
        size: '',
        color: '',
        price: null,
        stock: 0,
        active: true,
      );

  factory _VariantDraft.fromModel(ProductVariantModel model) => _VariantDraft(
        id: model.id,
        sku: model.sku,
        name: model.name,
        size: model.options['size'] ?? '',
        color: model.options['color'] ?? '',
        price: model.price,
        stock: model.stock,
        active: model.active,
      );

  final String id;
  final TextEditingController sku;
  final TextEditingController name;
  final TextEditingController size;
  final TextEditingController color;
  final TextEditingController price;
  final TextEditingController stock;
  bool active;

  Map<String, dynamic> toRequest() => {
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

class _VariantEditor extends StatelessWidget {
  const _VariantEditor({
    required this.index,
    required this.draft,
    required this.canRemove,
    required this.onRemove,
  });

  final int index;
  final _VariantDraft draft;
  final bool canRemove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Variant ${index + 1}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove variant',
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
                    controller: draft.sku,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 64,
                    decoration: const InputDecoration(labelText: 'SKU'),
                    validator: _requiredVariantField,
                  ),
                ),
                SizedBox(
                  width: 280,
                  child: TextFormField(
                    controller: draft.name,
                    maxLength: 120,
                    decoration: const InputDecoration(labelText: 'Option name'),
                    validator: _requiredVariantField,
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextFormField(
                    controller: draft.size,
                    decoration: const InputDecoration(
                      labelText: 'Size (optional)',
                    ),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextFormField(
                    controller: draft.color,
                    decoration: const InputDecoration(
                      labelText: 'Color (optional)',
                    ),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextFormField(
                    controller: draft.price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [_PriceInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Price',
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
                    controller: draft.stock,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(7),
                    ],
                    decoration: const InputDecoration(labelText: 'Stock'),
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
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(_notPriceChars, '');
    if (text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    final dotIndex = text.indexOf('.');
    var whole = dotIndex == -1 ? text : text.substring(0, dotIndex);
    var decimal = dotIndex == -1 ? '' : text.substring(dotIndex + 1);

    whole = whole.length > 7 ? whole.substring(0, 7) : whole;
    decimal = decimal.replaceAll('.', '');
    decimal = decimal.length > 2 ? decimal.substring(0, 2) : decimal;

    final nextText = dotIndex == -1 ? whole : '$whole.$decimal';
    return TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
  }
}
