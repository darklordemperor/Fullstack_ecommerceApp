import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/feedback/app_messenger.dart';
import 'package:ecommerce_frontend/core/network/offline_status.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/cart/domain/entities/buy_again.dart';
import 'package:ecommerce_frontend/features/cart/presentation/providers/cart_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Puts the order's products back into the cart at today's prices and says
/// what could not be added.
class BuyAgainButton extends ConsumerStatefulWidget {
  const BuyAgainButton({required this.orderId, super.key});

  final String orderId;

  @override
  ConsumerState<BuyAgainButton> createState() => _BuyAgainButtonState();
}

class _BuyAgainButtonState extends ConsumerState<BuyAgainButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    key: AppWidgetKeys.orderBuyAgainButton,
    onPressed: _busy || ref.watch(offlineProvider) ? null : _buyAgain,
    icon: const Icon(Icons.replay_rounded),
    label: Text(context.l10n.buyAgain),
  );

  Future<void> _buyAgain() async {
    final context = this.context;
    final l10n = context.l10n;
    final messenger = ref.read(appMessengerProvider);
    setState(() => _busy = true);
    try {
      final result = await ref.read(cartProvider.notifier).buyAgain(widget.orderId);
      if (!context.mounted) return;
      if (result.missing.isEmpty) {
        const CartRoute().go(context);
        return;
      }
      final openCart = await showDialog<bool>(
        context: context,
        routeSettings: const RouteSettings(name: 'buy-again-missing'),
        builder: (_) => BuyAgainMissingDialog(result: result),
      );
      if (openCart == true && context.mounted) const CartRoute().go(context);
    } catch (error) {
      if (context.mounted) messenger.show(context, friendlyError(error, l10n));
    } finally {
      if (context.mounted) setState(() => _busy = false);
    }
  }
}

/// Lists the lines that did not go back into the cart in full.
class BuyAgainMissingDialog extends StatelessWidget {
  const BuyAgainMissingDialog({required this.result, super.key});

  final BuyAgainResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(result.added == 0 ? l10n.buyAgainNothingTitle : l10n.buyAgainSomeTitle),
      content: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          for (final line in result.missing)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.sm),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(line.label, style: const TextStyle(fontWeight: .w700)),
                  Text(switch (line.reason) {
                    .soldOut => l10n.buyAgainSoldOut,
                    .fewerLeft => l10n.buyAgainFewerLeft(line.added, line.requested),
                    .unavailable || null => l10n.buyAgainUnavailable,
                  }),
                ],
              ),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.close)),
        if (result.added > 0)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.buyAgainOpenCart),
          ),
      ],
    );
  }
}
