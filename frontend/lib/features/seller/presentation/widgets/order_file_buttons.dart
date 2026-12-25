import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/share/marketplace_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/order_file_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for the days and shares the shop's orders of those days as CSV.
class DownloadOrdersButton extends ConsumerWidget {
  const DownloadOrdersButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloading = ref.watch(ordersDownloaderProvider).isLoading;
    ref.listen(ordersDownloaderProvider, (_, next) => _reportError(context, ref, next));
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        key: AppWidgetKeys.downloadOrders,
        onPressed: downloading ? null : () => _choose(context, ref),
        icon: DownloadButtonIcon(icon: Icons.table_view_outlined, busy: downloading),
        label: Text(context.l10n.downloadOrders),
      ),
    );
  }

  Future<void> _choose(BuildContext context, WidgetRef ref) async {
    final origin = shareOriginForContext(context);
    final now = DateTimeX.nowLocal();
    final today = DateTime(now.year, now.month, now.day);
    final days = await showDateRangePicker(
      context: context,
      routeSettings: const RouteSettings(name: 'download-orders-days'),
      helpText: context.l10n.downloadOrdersDays,
      saveText: context.l10n.downloadOrdersSave,
      firstDate: DateTime(today.year - 5),
      lastDate: today,
      initialDateRange: DateTimeRange(
        start: DateTime(today.year, today.month, today.day - 29),
        end: today,
      ),
    );
    if (days == null || !context.mounted) return;
    await ref.read(ordersDownloaderProvider.notifier).download(days.start, days.end, origin);
  }
}

/// Shares the packing slip of an order in the app's language. Hidden for an
/// order without a parcel: unpaid, cancelled or refunded.
class PackingSlipButton extends ConsumerWidget {
  const PackingSlipButton({super.key, required this.orderId, required this.status});

  final String orderId;
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!const {'paid', 'processing', 'shipped', 'delivered'}.contains(status)) {
      return const SizedBox.shrink();
    }
    final provider = packingSlipDownloaderProvider(orderId);
    final downloading = ref.watch(provider).isLoading;
    ref.listen(provider, (_, next) => _reportError(context, ref, next));
    final language = Localizations.localeOf(context).languageCode == 'th' ? 'th' : 'en';
    return TextButton.icon(
      key: AppWidgetKeys.packingSlip(orderId),
      onPressed: downloading
          ? null
          : () => ref
                .read(provider.notifier)
                .download(shareOriginForContext(context), language: language),
      icon: DownloadButtonIcon(icon: Icons.print_outlined, busy: downloading),
      label: Text(context.l10n.packingSlip),
    );
  }
}

void _reportError(BuildContext context, WidgetRef ref, AsyncValue<void> result) {
  final error = result.error;
  if (result.isLoading || error == null) return;
  ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
}

/// The button's icon, or a spinner while its file downloads.
@visibleForTesting
class DownloadButtonIcon extends StatelessWidget {
  const DownloadButtonIcon({required this.icon, required this.busy});

  final IconData icon;
  final bool busy;

  @override
  Widget build(BuildContext context) => busy
      ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
      : Icon(icon);
}
