import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/seller_profile_model.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_profile_editor_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/shop_holiday_banner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Closes the shop until a return date, or opens it again.
class ShopHolidaySection extends ConsumerStatefulWidget {
  const ShopHolidaySection({required this.profile, super.key});

  final SellerProfileModel profile;

  @override
  ConsumerState<ShopHolidaySection> createState() => _ShopHolidaySectionState();
}

class _ShopHolidaySectionState extends ConsumerState<ShopHolidaySection> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final until = widget.profile.holidayUntil;
    return AppInfoPanel(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(l10n.shopHolidayTitle, style: Theme.of(context).textTheme.titleMedium),
          AppSpace.gapXs,
          Text(l10n.shopHolidayHelp),
          AppSpace.gapMd,
          if (until == null)
            OutlinedButton.icon(
              key: AppWidgetKeys.shopHolidayStart,
              onPressed: _busy ? null : _start,
              icon: const Icon(Icons.beach_access_outlined),
              label: Text(l10n.shopHolidayStart),
            )
          else ...[
            ShopHolidayBanner(until: until, message: widget.profile.holidayMessage),
            AppSpace.gapSm,
            FilledButton.tonalIcon(
              key: AppWidgetKeys.shopHolidayEnd,
              onPressed: _busy ? null : () => _run((editor) => editor.endHoliday()),
              icon: const Icon(Icons.storefront_outlined),
              label: Text(l10n.shopHolidayEnd),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _start() async {
    final context = this.context;
    final today = DateUtils.dateOnly(.now());
    final day = await showDatePicker(
      context: context,
      routeSettings: const RouteSettings(name: 'shop-holiday-date'),
      helpText: context.l10n.shopHolidayReturnDate,
      firstDate: DateUtils.addDaysToDate(today, 1),
      lastDate: DateUtils.addDaysToDate(today, 89),
      initialDate: DateUtils.addDaysToDate(today, 7),
    );
    if (day == null || !context.mounted) return;
    final message = await showDialog<String>(
      context: context,
      routeSettings: const RouteSettings(name: 'shop-holiday-message'),
      builder: (_) => const ShopHolidayMessageDialog(),
    );
    if (message == null || !context.mounted) return;
    await _run((editor) => editor.startHoliday(day, message));
  }

  Future<void> _run(Future<Object?> Function(SellerProfileEditor editor) action) async {
    final context = this.context;
    setState(() => _busy = true);
    final error = await action(ref.read(sellerProfileEditorProvider.notifier));
    if (!context.mounted) return;
    setState(() => _busy = false);
    if (error == null) return;
    ref.read(appMessengerProvider).show(context, friendlyError(error, context.l10n));
  }
}

/// Asks for the optional message customers read during the holiday.
class ShopHolidayMessageDialog extends StatefulWidget {
  const ShopHolidayMessageDialog({super.key});

  @override
  State<ShopHolidayMessageDialog> createState() => _ShopHolidayMessageDialogState();
}

class _ShopHolidayMessageDialogState extends State<ShopHolidayMessageDialog> {
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.shopHolidayMessageTitle),
      content: TextField(
        key: AppWidgetKeys.shopHolidayMessage,
        controller: _message,
        minLines: 2,
        maxLines: 4,
        maxLength: 200,
        decoration: InputDecoration(labelText: l10n.shopHolidayMessageLabel),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(
          key: AppWidgetKeys.shopHolidayConfirm,
          onPressed: () => Navigator.of(context).pop(_message.text.trim()),
          child: Text(l10n.shopHolidayStart),
        ),
      ],
    );
  }
}
