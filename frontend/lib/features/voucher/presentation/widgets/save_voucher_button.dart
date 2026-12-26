import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/voucher/presentation/providers/voucher_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Puts a shop's voucher into the wallet, or takes it out again.
class SaveVoucherButton extends ConsumerStatefulWidget {
  const SaveVoucherButton({super.key, required this.voucherId});

  final String voucherId;

  @override
  ConsumerState<SaveVoucherButton> createState() => _SaveVoucherButtonState();
}

class _SaveVoucherButtonState extends ConsumerState<SaveVoucherButton> {
  bool _busy = false;

  Future<void> _toggle({required bool saved}) async {
    final context = this.context;
    setState(() => _busy = true);
    final error = await ref
        .read(voucherWalletProvider.notifier)
        .setSaved(widget.voucherId, saved: saved);
    if (!context.mounted) return;
    setState(() => _busy = false);
    final l10n = context.l10n;
    final done = saved ? l10n.voucherSaved : l10n.voucherRemoved;
    ref.read(appMessengerProvider).show(context, error == null ? done : friendlyError(error, l10n));
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(
      voucherWalletProvider.select(
        (wallet) => wallet.value?.any((item) => item.voucher.id == widget.voucherId),
      ),
    );
    return IconButton(
      key: AppWidgetKeys.saveVoucher(widget.voucherId),
      tooltip: saved == true ? context.l10n.voucherRemove : context.l10n.voucherSave,
      isSelected: saved ?? false,
      onPressed: _busy || saved == null ? null : () => _toggle(saved: !saved),
      icon: const Icon(Icons.bookmark_add_outlined),
      selectedIcon: const Icon(Icons.bookmark_added),
    );
  }
}
