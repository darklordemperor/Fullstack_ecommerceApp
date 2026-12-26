import 'dart:ui';

import 'package:ecommerce_frontend/core/lifecycle/app_shown.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/domain/repositories/growth_repository.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The refunds page refreshes every ten seconds while one is processed.
void main() {
  const delay = Duration(seconds: 10);
  late _Refunds refunds;
  late ProviderContainer container;

  setUp(() {
    refunds = _Refunds();
    container = ProviderContainer(overrides: [growthRepositoryProvider.overrideWithValue(refunds)]);
    addTearDown(container.dispose);
  });

  void send(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);

  testWidgets('waits while the app is in the background and runs on return', (tester) async {
    container
      ..listen(refundRequestsProvider, (_, _) {})
      ..listen(appShownProvider, (_, _) {});
    await tester.pump();
    await tester.pump(delay);
    expect(refunds.reads, 2);

    send(tester, [.inactive, .hidden, .paused]);
    await tester.pump(delay * 5);
    expect(refunds.reads, 2);

    send(tester, [.hidden, .inactive, .resumed]);
    await tester.pump();
    expect(refunds.reads, 3);
    await tester.pump(delay);
    expect(refunds.reads, 4);
    container.dispose();
  });

  testWidgets('waits while no page shows the refunds', (tester) async {
    final page = container.listen(refundRequestsProvider, (_, _) {});
    await tester.pump();
    page.close();
    await tester.pump(delay * 5);
    expect(refunds.reads, 1);

    container.listen(refundRequestsProvider, (_, _) {});
    await tester.pump();
    expect(refunds.reads, 2);

    container.dispose();
    await tester.pump(delay * 2);
    expect(refunds.reads, 2);
  });
}

class _Refunds extends Fake implements GrowthRepository {
  int reads = 0;

  @override
  Future<PagedList<RefundRequestModel>> refundRequests({int page = 1}) async {
    reads++;
    return PagedList([
      .fromJson({'id': 'refund-1', 'status': 'approved_pending_provider'}),
    ]);
  }
}
