import 'package:ecommerce_frontend/features/returns/presentation/widgets/return_widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a long status wraps instead of fading out at 200% text on a phone', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const status = 'กำลังตรวจสอบการคืนเงิน';
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const .linear(2)),
          child: child!,
        ),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: ReturnCard(
              title: 'คำสั่งซื้อ #f39f49be · ฿1,330.00',
              subtitle: 'ขอคืนเงิน · สินค้าเสียหาย',
              status: status,
              open: false,
              details: [],
              actions: [],
            ),
          ),
        ),
      ),
    );
    final paragraph = tester.renderObject<RenderParagraph>(find.text(status));
    expect(
      paragraph.textSize.width,
      lessThanOrEqualTo(paragraph.size.width),
      reason: 'the status wraps rather than fading out',
    );
    expect(paragraph.textSize.height, lessThanOrEqualTo(paragraph.size.height));
    // Nothing around it clips the wrapped lines: the text sits inside the card.
    final card = tester.getRect(find.byType(ReturnCard));
    final text = tester.getRect(find.text(status));
    expect(card.contains(text.topLeft) && card.contains(text.bottomRight), isTrue);
    expect(find.byType(Chip), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
