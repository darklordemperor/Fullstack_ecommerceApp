import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/ship_orders_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The two files: the waiting orders to download and the filled-in ones.
class ShipOrdersFilePanel extends ConsumerWidget {
  const ShipOrdersFilePanel({super.key, required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return AppInfoPanel(
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(l10n.shipOrdersHelp),
          AppSpace.gapMd,
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              Builder(
                builder: (buttonContext) => OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => ref
                            .read(shipOrdersProvider.notifier)
                            .download(shareOriginForContext(buttonContext)),
                  icon: const Icon(Icons.download_outlined),
                  label: Text(l10n.shipOrdersDownload),
                ),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => ref.read(shipOrdersProvider.notifier).chooseFile(),
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(l10n.productUpdateChooseFile),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
