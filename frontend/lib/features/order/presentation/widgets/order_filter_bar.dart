import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/theme/app_dimens.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_filter.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Searches the orders of [side] and narrows them to one group of statuses.
class OrderFilterBar extends ConsumerStatefulWidget {
  const OrderFilterBar({required this.side, super.key});

  final OrderListSide side;

  @override
  ConsumerState<OrderFilterBar> createState() => _OrderFilterBarState();
}

class _OrderFilterBarState extends ConsumerState<OrderFilterBar> {
  static const _pauseBeforeSearching = Duration(milliseconds: 350);

  /// The API refuses longer searches.
  static const _longestSearch = 100;

  final _text = TextEditingController();
  Timer? _pause;

  @override
  void dispose() {
    _pause?.cancel();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // "Show all orders" clears the choice from outside this bar.
    ref.listen(orderListFilterProvider(widget.side), (_, next) {
      if (next.isEmpty && _pause == null) _text.clear();
    });
    final selected = ref.watch(
      orderListFilterProvider(widget.side).select((filter) => filter.group),
    );
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.md, top: AppSpace.md, right: AppSpace.md),
          child: ListenableBuilder(
            listenable: _text,
            builder: (context, _) => TextField(
              key: AppWidgetKeys.orderSearch,
              controller: _text,
              onChanged: _typed,
              onSubmitted: _search,
              inputFormatters: [LengthLimitingTextInputFormatter(_longestSearch)],
              textInputAction: .search,
              decoration: InputDecoration(
                hintText: switch (widget.side) {
                  .customer => context.l10n.ordersSearchHint,
                  .shop => context.l10n.shopOrdersSearchHint,
                },
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _text.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: context.l10n.clearSearch,
                        onPressed: () {
                          _text.clear();
                          _search('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: .horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md, vertical: AppSpace.sm),
          child: Row(
            spacing: AppSpace.sm,
            children: [
              for (final group in OrderStatusGroup.values)
                ChoiceChip(
                  key: AppWidgetKeys.orderGroup(group.name),
                  label: Text(_label(context, group)),
                  selected: selected == group,
                  onSelected: (_) =>
                      ref.read(orderListFilterProvider(widget.side).notifier).show(group),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _label(BuildContext context, OrderStatusGroup group) => switch (group) {
    .all => context.l10n.orderGroupAll,
    .toPay => context.l10n.orderGroupToPay,
    .toShip => context.l10n.orderGroupToShip,
    .shipped || .delivered || .cancelled || .refunded => orderStatusLabel(context, group.name),
  };

  void _typed(String text) {
    _pause?.cancel();
    _pause = Timer(_pauseBeforeSearching, () => _search(text));
  }

  void _search(String text) {
    _pause?.cancel();
    ref.read(orderListFilterProvider(widget.side).notifier).search(text);
    _pause = null;
  }
}
