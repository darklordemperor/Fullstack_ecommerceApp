import 'package:ecommerce_frontend/core/extensions/money_extensions.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_commerce_ui.dart';
import 'package:ecommerce_frontend/core/widget/app_skeleton.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/opened_product_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The product page while its product loads: the photo, name and price come
/// from the card that opened it, in the places they keep.
class ProductPreviewBody extends ConsumerWidget {
  const ProductPreviewBody({super.key, required this.preview});

  final ProductPreview preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moneyLocale = ref.watch(moneyLocaleProvider);
    final title = Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: .w900);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 840;
        return ListView(
          physics: const NeverScrollableScrollPhysics(),
          children: [
            Flex(
              direction: wide ? .horizontal : .vertical,
              crossAxisAlignment: .start,
              children: [
                Container(
                  width: wide ? constraints.maxWidth * .48 : constraints.maxWidth,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.all(.circular(26)),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Hero(
                        tag: AppHeroTags.productImage(preview.id),
                        child: AppProductImage(image: preview.image, semanticLabel: preview.name),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: wide ? constraints.maxWidth * .52 : constraints.maxWidth,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Text(preview.name, style: title),
                        const SizedBox(height: 8),
                        AppGradientText(preview.price.asCurrency(moneyLocale), style: title),
                        AppSpace.gapLg,
                        const AppSkeletonPulse(child: AppSkeletonBox(height: 96)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
