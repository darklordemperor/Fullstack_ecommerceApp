import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_timeline.dart';
import 'package:ecommerce_frontend/features/order/presentation/providers/order_provider.dart';
import 'package:ecommerce_frontend/features/order/presentation/widgets/order_timeline_card.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_order_recipient.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

OrderModel _order(String status, [Map<String, Object?> extra = const {}]) => .fromJson({
  'id': 'order-1',
  'status': status,
  'payment_status': status == 'pending_payment' ? 'pending' : 'paid',
  'total_satang': 1000,
  'created_at': '2026-12-01T01:00:00Z',
  'items': <Object>[],
  ...extra,
});

List<(OrderTimelineStage, bool)> _stages(OrderModel order) => [
  for (final step in orderTimeline(order)) (step.stage, step.reached),
];

void main() {
  test('an unpaid order has only been placed', () {
    expect(_stages(_order('pending_payment')), [
      (OrderTimelineStage.placed, true),
      (OrderTimelineStage.paid, false),
      (OrderTimelineStage.processing, false),
      (OrderTimelineStage.shipped, false),
      (OrderTimelineStage.delivered, false),
    ]);
  });

  test('a shipped order has reached shipping with its recorded times', () {
    final order = _order('shipped', {
      'paid_at': '2026-12-01T02:00:00Z',
      'processing_at': '2026-12-01T03:00:00Z',
      'shipped_at': '2026-12-01T04:00:00Z',
    });
    final steps = orderTimeline(order);
    expect([for (final (_, reached) in _stages(order)) reached], [true, true, true, true, false]);
    expect(steps[3].at, DateTime.utc(2026, 12, 1, 4));
  });

  test('older orders without recorded times still show the stages they reached', () {
    final steps = orderTimeline(_order('delivered'));
    expect(steps.every((step) => step.reached), isTrue);
    expect(steps.skip(1).every((step) => step.at == null), isTrue);
  });

  test('a cancelled order stops after it was placed', () {
    expect(_stages(_order('cancelled', {'cancelled_at': '2026-12-01T01:30:00Z'})), [
      (OrderTimelineStage.placed, true),
      (OrderTimelineStage.cancelled, true),
    ]);
  });

  test('an order its shop cancelled shows the payment, and then the refund', () {
    final times = {
      'paid_at': '2026-12-01T02:00:00Z',
      'cancelled_at': '2026-12-01T03:00:00Z',
      'refunded_at': '2026-12-01T03:01:00Z',
    };
    const cancelled = [
      OrderTimelineStage.placed,
      OrderTimelineStage.paid,
      OrderTimelineStage.cancelled,
    ];
    List<OrderTimelineStage> stages(String status) => [
      for (final step in orderTimeline(_order(status, times))) step.stage,
    ];
    expect(stages('cancelled'), cancelled);
    expect(stages('refunded'), [...cancelled, OrderTimelineStage.refunded]);
  });

  test('a refund follows the stages the order reached', () {
    final order = _order('refunded', {
      'paid_at': '2026-12-01T02:00:00Z',
      'processing_at': '2026-12-01T03:00:00Z',
      'shipped_at': '2026-12-01T04:00:00Z',
      'delivered_at': '2026-12-01T05:00:00Z',
      'refunded_at': '2026-12-03T05:00:00Z',
    });
    final stages = [for (final (stage, _) in _stages(order)) stage];
    expect(stages.last, OrderTimelineStage.refunded);
    expect(stages.length, 6);
  });

  testWidgets('the timeline shows tracking and copies the number', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final order = _order('shipped', {
      'paid_at': '2026-12-01T02:00:00Z',
      'shipped_at': '2026-12-01T04:00:00Z',
      'tracking_carrier': 'Thailand Post',
      'tracking_number': 'EF123456789TH',
      'parcel_events': [
        {'status': 'picked_up', 'at': '2026-12-01T05:00:00Z'},
        {'status': 'out_for_delivery', 'at': '2026-12-02T05:00:00Z'},
        {'status': 'something_newer', 'at': '2026-12-02T06:00:00Z'},
      ],
    });
    expect(order.parcelEvents, hasLength(2), reason: 'an unknown step is left out');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          customerOrderProvider('order-1').overrideWithBuild((ref, notifier) async => order),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(child: OrderTimelineCard(orderId: 'order-1')),
          ),
        ),
      ),
    );
    await tester.pumpUntilSettled();

    expect(find.text('Order progress'), findsOneWidget);
    expect(find.text('Shipped'), findsOneWidget);
    expect(find.text('Thailand Post EF123456789TH'), findsOneWidget);
    expect(find.textContaining('Picked up by the carrier'), findsOneWidget);
    expect(find.textContaining('Out for delivery'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.orderCopyTrackingButton));
    await tester.pumpUntilSettled();
    expect(copied, ['EF123456789TH']);
    expect(find.text('Tracking number copied'), findsOneWidget);
  });

  testWidgets('the seller sees and copies the delivery details', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SellerOrderRecipient(
            recipient: 'Ada Lovelace',
            phone: '0812345678',
            address: '1 Test Road, Bangkok 10260',
          ),
        ),
      ),
    );

    expect(find.text('Ship to'), findsOneWidget);
    expect(find.text('0812345678'), findsOneWidget);
    await tester.tap(find.text('Copy delivery details'));
    await tester.pumpUntilSettled();
    expect(copied, ['Ada Lovelace\n0812345678\n1 Test Road, Bangkok 10260']);
  });
}
