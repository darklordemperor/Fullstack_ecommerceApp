import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/order_shipping.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/ship_orders_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/product_import_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/parcel_carrier_field.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/ship_orders_file_panel.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/ship_orders_review.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Ships many orders at once: type the tracking numbers here or fill in a
/// file, see every problem, then ship.
class ShipOrdersScreen extends ConsumerStatefulWidget {
  const ShipOrdersScreen({super.key});

  @override
  ConsumerState<ShipOrdersScreen> createState() => _ShipOrdersScreenState();
}

class _ShipOrdersScreenState extends ConsumerState<ShipOrdersScreen> {
  final _carrier = TextEditingController();

  /// The typed numbers by order; kept while their rows are scrolled away.
  final _numbers = <String, TextEditingController>{};

  @override
  void dispose() {
    _carrier.dispose();
    for (final number in _numbers.values) {
      number.dispose();
    }
    super.dispose();
  }

  List<ShipParcel> _parcels(List<OrderToShip> orders) => [
    for (final order in orders)
      if (_numbers[order.id]?.text.trim() case final number? when number.isNotEmpty)
        ShipParcel(orderId: order.id, carrier: _carrier.text.trim(), trackingNumber: number),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shipping = ref.watch(shipOrdersProvider);
    final waiting = ref.watch(ordersToShipProvider);
    final result = shipping.isLoading ? null : shipping.value;
    final orders = waiting.value ?? const [];
    final ready = (result?.checkedOnly ?? false) ? result!.orders.length : 0;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton(), title: Text(l10n.shipOrdersTitle)),
      bottomNavigationBar: switch (result) {
        _ when ready > 0 => AppActionBar(
          child: FilledButton(
            key: AppWidgetKeys.shipOrdersConfirm,
            onPressed: () => ref.read(shipOrdersProvider.notifier).ship(),
            child: Text(l10n.shipOrdersConfirm(ready)),
          ),
        ),
        null when !shipping.isLoading && orders.isNotEmpty => AppActionBar(
          child: ListenableBuilder(
            listenable: .merge([
              _carrier,
              for (final order in orders) _numbers.putIfAbsent(order.id, TextEditingController.new),
            ]),
            builder: (context, _) {
              final parcels = _parcels(orders);
              return FilledButton(
                key: AppWidgetKeys.shipOrdersCheck,
                onPressed: parcels.isEmpty || _carrier.text.trim().isEmpty
                    ? null
                    : () => ref.read(shipOrdersProvider.notifier).check(parcels),
                child: Text(l10n.shipOrdersCheck(parcels.length)),
              );
            },
          ),
        ),
        _ => null,
      },
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const .all(AppSpace.lg),
            sliver: SliverToBoxAdapter(child: ShipOrdersFilePanel(busy: shipping.isLoading)),
          ),
          if (shipping.isLoading) const SliverToBoxAdapter(child: LinearProgressIndicator()),
          if (shipping.error case final error? when !shipping.isLoading)
            SliverPadding(
              padding: const .symmetric(horizontal: AppSpace.lg),
              sliver: SliverToBoxAdapter(child: ProductImportProblem(friendlyError(error, l10n))),
            ),
          if (result != null)
            ShipOrdersReview(result)
          else if (!shipping.isLoading) ...[
            if (waiting.error case final error?)
              SliverToBoxAdapter(
                child: AppErrorState(
                  message: friendlyError(error, l10n),
                  onRetry: () => ref.invalidate(ordersToShipProvider),
                ),
              )
            else if (waiting.isLoading)
              const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()))
            else if (orders.isEmpty)
              SliverToBoxAdapter(
                child: AppEmptyState(
                  icon: Icons.local_shipping_outlined,
                  title: l10n.shipOrdersNoneTitle,
                  message: l10n.shipOrdersNoneBody,
                ),
              )
            else ...[
              SliverPadding(
                padding: const .all(AppSpace.lg),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Text(l10n.shipOrdersTypeHelp),
                      AppSpace.gapSm,
                      ParcelCarrierField(controller: _carrier),
                    ],
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index];
                  return ListTile(
                    title: Text('#${shortOrderId(order.id)} · ${order.recipient}'),
                    subtitle: Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        Text(order.products),
                        TextField(
                          key: AppWidgetKeys.shipOrderNumber(order.id),
                          controller: _numbers.putIfAbsent(order.id, TextEditingController.new),
                          maxLength: 100,
                          decoration: InputDecoration(
                            labelText: l10n.trackingNumber,
                            counterText: '',
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
          const SliverToBoxAdapter(child: AppSpace.gapXl),
        ],
      ),
    );
  }
}
