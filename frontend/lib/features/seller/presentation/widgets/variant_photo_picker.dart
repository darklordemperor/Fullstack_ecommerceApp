import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Lets a seller choose which of the product's photos shows one variant.
/// Tapping the chosen photo again takes it off.
class VariantPhotoPicker extends StatelessWidget {
  const VariantPhotoPicker({
    super.key,
    required this.photos,
    required this.selected,
    required this.onChanged,
  });

  static const double _size = 56;

  final List<String> photos;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(l10n.variantPhoto, style: Theme.of(context).textTheme.labelLarge),
        AppSpace.gapXs,
        if (photos.isEmpty)
          Text(l10n.variantPhotoAddFirst)
        else
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              for (final (index, photo) in photos.indexed)
                Semantics(
                  label: l10n.variantPhotoNumber(index + 1),
                  button: true,
                  selected: photo == selected,
                  excludeSemantics: true,
                  onTap: () => onChanged(photo == selected ? null : photo),
                  child: InkWell(
                    borderRadius: AppRadius.brSm,
                    onTap: () => onChanged(photo == selected ? null : photo),
                    child: Container(
                      foregroundDecoration: BoxDecoration(
                        borderRadius: AppRadius.brSm,
                        border: .fromBorderSide(
                          photo == selected
                              ? BorderSide(color: colors.primary, width: 3)
                              : BorderSide(color: colors.outlineVariant),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: AppRadius.brSm,
                        child: AppProductImage(image: photo, width: _size, height: _size),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
