import 'package:ecommerce_frontend/core/router/tab_reselect.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

/// The same product can be on two tabs. Opening it from one of them flies that
/// tab's photo only, there and back.
void main() {
  testWidgets('a page opened over the tabs takes the photo of the open tab', (tester) async {
    const product = Scaffold(
      body: Hero(tag: 'photo', child: Text('product photo')),
    );
    StatefulShellBranch tab(int index) => StatefulShellBranch(
      routes: [
        GoRoute(
          path: '/tab$index',
          builder: (_, _) => ScrollToTopOnReselect(
            tab: index,
            child: Hero(tag: 'photo', child: Text('photo on tab $index')),
          ),
        ),
      ],
    );
    final router = GoRouter(
      initialLocation: '/tab0',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => Scaffold(
            body: shell,
            bottomNavigationBar: TextButton(
              onPressed: () => shell.goBranch(1),
              child: const Text('second tab'),
            ),
          ),
          branches: [tab(0), tab(1)],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(child: MaterialApp.router(routerConfig: router)));
    await tester.tap(find.text('second tab'));
    await tester.pumpUntilSettled();

    final pages = tester.state<NavigatorState>(find.byType(Navigator).first);
    final closed = pages.push(MaterialPageRoute<void>(builder: (_) => product));
    await tester.pumpUntilSettled();
    expect(tester.takeException(), isNull);
    expect(find.text('product photo'), findsOneWidget);

    pages.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // In flight, the photo is drawn above both pages.
    expect(find.text('photo on tab 1'), findsOneWidget);
    await tester.pumpUntilSettled();
    expect(tester.takeException(), isNull);
    expect(find.text('photo on tab 1').hitTestable(), findsOneWidget);
    await closed;
  });
}
