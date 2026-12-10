import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/duration_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/flash_sale/presentation/providers/flash_sale_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const flashSaleCountdownTick = Duration(seconds: 1);

/// "Ends in 1:02:03", ticking every second until the sale ends.
class FlashSaleCountdown extends StatefulWidget {
  const FlashSaleCountdown({required this.endsAt, this.style, this.label, super.key});

  final DateTime endsAt;
  final TextStyle? style;

  /// Builds the text from the remaining clock; defaults to "Ends in …".
  final String Function(BuildContext context, String clock)? label;

  @override
  State<FlashSaleCountdown> createState() => _FlashSaleCountdownState();
}

class _FlashSaleCountdownState extends State<FlashSaleCountdown> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void didUpdateWidget(covariant FlashSaleCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endsAt != widget.endsAt) _restart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _restart() {
    _timer?.cancel();
    _remaining = _calculateRemaining();
    if (_remaining == Duration.zero) return;
    _timer = Timer.periodic(flashSaleCountdownTick, (_) {
      if (!context.mounted) return;
      final remaining = _calculateRemaining();
      setState(() => _remaining = remaining);
      if (remaining == Duration.zero) _timer?.cancel();
    });
  }

  Duration _calculateRemaining() {
    final remaining = widget.endsAt.toLocal().difference(DateTimeX.nowLocal());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  @override
  Widget build(BuildContext context) {
    // Sales run up to a week: past a day the clock leads with days.
    final days = _remaining.inDays;
    final clock = days > 0
        ? context.l10n.flashSaleDaysClock(days, (_remaining - Duration(days: days)).clock)
        : _remaining.clock;
    final text = _remaining == Duration.zero
        ? context.l10n.flashSaleEnded
        : (widget.label?.call(context, clock) ?? context.l10n.flashSaleEndsIn(clock));
    return Text(text, style: widget.style);
  }
}

/// The flash sale panel on a product page: countdown, units left and the
/// per-customer limit.
class FlashSaleBanner extends StatelessWidget {
  const FlashSaleBanner({
    required this.discountPercent,
    required this.endsAt,
    required this.remainingUnits,
    required this.soldShare,
    required this.perCustomerLimit,
    super.key,
  });

  final int discountPercent;
  final DateTime endsAt;
  final int remainingUnits;

  /// Share of the sale units sold, 0 to 1.
  final double soldShare;
  final int perCustomerLimit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return AppInfoPanel(
      key: AppWidgetKeys.flashSaleBanner,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FlashSaleDiscountBadge(discountPercent: discountPercent),
              Text(
                l10n.flashSaleTitle,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
              FlashSaleCountdown(
                endsAt: endsAt,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          AppSpace.gapSm,
          ClipRRect(
            borderRadius: AppRadius.brPill,
            child: LinearProgressIndicator(value: soldShare, minHeight: 6),
          ),
          AppSpace.gapSm,
          Text(l10n.flashSaleUnitsLeft(remainingUnits)),
          Text(
            l10n.flashSalePerCustomer(perCustomerLimit),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// The home rail of products on flash sale now. It hides itself when no
/// sale runs or the list cannot load.
class FlashSaleRail extends ConsumerWidget {
  const FlashSaleRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sales = ref.watch(activeFlashSalesProvider);
    final items = sales.value ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final endsFirst = items.first.flashSale;
    return Padding(
      key: AppWidgetKeys.flashSaleRail,
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Icons.bolt_rounded, color: theme.colorScheme.primary),
                AppSpace.gapXs,
                Expanded(
                  child: endsFirst == null
                      ? Text(
                          context.l10n.flashSaleTitle,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                        )
                      : FlashSaleCountdown(
                          endsAt: endsFirst.endsAt,
                          label: (context, clock) => context.l10n.flashSaleSeeAll(clock),
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 340 + 120 * (MediaQuery.textScalerOf(context).scale(1) - 1),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, index) => SizedBox(
                width: 168,
                child: ProductCard(
                  productId: items[index].id,
                  name: items[index].name,
                  image: items[index].mainImage,
                  category: items[index].category,
                  price: items[index].price,
                  salePrice: items[index].flashSale?.salePrice,
                  saleDiscountPercent: items[index].flashSale?.discountPercent,
                  sellerName: items[index].sellerName,
                  onTap: () => ProductDetailRoute(id: items[index].id).push<void>(context),
                  onSellerTap: () =>
                      SellerProfileRoute(seller: items[index].sellerId).push<void>(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
