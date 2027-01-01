import 'package:ecommerce_frontend/core/widget/app_sectioned_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpList(WidgetTester tester, {required int rows}) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AppSectionedList(
          padding: const EdgeInsets.all(8),
          leading: const [Text('First')],
          itemCount: rows,
          itemBuilder: (_, index) => SizedBox(height: 50, child: Text('Row $index')),
          trailing: const [
            TextField(),
            Text('Last'),
          ],
        ),
      ),
    ),
  );

  testWidgets('builds only the rows near the screen, and the end when it is reached', (
    tester,
  ) async {
    await pumpList(tester, rows: 500);
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Row 0'), findsOneWidget);
    expect(find.text('Row 499', skipOffstage: false), findsNothing);
    expect(find.text('Last', skipOffstage: false), findsNothing);

    final position = tester.state<ScrollableState>(find.byType(Scrollable)).position;
    while (position.extentAfter > 0) {
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
    }
    expect(find.text('Row 499'), findsOneWidget);
    expect(find.text('Last'), findsOneWidget);
  });

  testWidgets('keeps what was typed after the rows when a row is added', (tester) async {
    await pumpList(tester, rows: 2);
    await tester.enterText(find.byType(TextField), 'typed');
    await pumpList(tester, rows: 3);
    expect(find.text('Row 2'), findsOneWidget);
    expect(find.text('typed'), findsOneWidget);
  });
}
