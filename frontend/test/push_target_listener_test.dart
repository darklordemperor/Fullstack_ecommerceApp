import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/features/push/domain/entities/push_target.dart';
import 'package:ecommerce_frontend/features/push/presentation/providers/push_provider.dart';
import 'package:ecommerce_frontend/features/push/presentation/widgets/push_target_listener.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

class _StubLifecycle extends PushLifecycle {
  _StubLifecycle(this.initial);

  final PushLifecycleState initial;

  @override
  PushLifecycleState build() => initial;
}

Future<ProviderContainer> _pump(WidgetTester tester, PushLifecycleState initial) async {
  final router = GoRouter(
    initialLocation: const HomeRoute().location,
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, _) => const PushTargetListener(child: Text('home')),
      ),
      GoRoute(
        path: '/products/:id',
        builder: (_, state) => Text('product ${state.pathParameters['id'] ?? ''}'),
      ),
      GoRoute(
        path: '/orders',
        builder: (_, _) => const Text('orders'),
        routes: [
          GoRoute(
            path: ':id',
            builder: (_, state) => Text('order ${state.pathParameters['id'] ?? ''}'),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  final container = ProviderContainer(
    overrides: [pushLifecycleProvider.overrideWith(() => _StubLifecycle(initial))],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpUntilSettled();
  return container;
}

void main() {
  testWidgets('a target waiting before the shell was built opens once it appears', (tester) async {
    final container = await _pump(
      tester,
      const PushLifecycleState(targetSerial: 1, pendingTarget: ProductPushTarget('p1')),
    );

    expect(find.text('product p1'), findsOneWidget);
    expect(container.read(pushLifecycleProvider).pendingTarget, isNull, reason: 'opened once');
  });

  testWidgets('a target tapped while the shell is open opens with typed routes', (tester) async {
    final container = await _pump(tester, const PushLifecycleState());
    expect(find.text('home'), findsOneWidget);

    container.read(pushLifecycleProvider.notifier).openTarget(const OrderPushTarget('o1'));
    await tester.pumpUntilSettled();

    expect(find.text('order o1'), findsOneWidget);
    expect(container.read(pushLifecycleProvider).pendingTarget, isNull);
  });
}
