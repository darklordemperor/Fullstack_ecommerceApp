import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/features/admin/domain/repositories/admin_repository.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/responsive_fixtures.dart';

void main() {
  test('listPageQuery sends a trimmed search only when there is one', () {
    expect(listPageQuery(2), isNot(contains('search')));
    expect(listPageQuery(1, search: '   '), isNot(contains('search')));
    expect(listPageQuery(1, search: ' teapot ')['search'], 'teapot');
  });

  test('the admin lists ask the server for the search, from page 1, and keep it for load more',
      () async {
    final repository = _RecordingAdminRepository();
    final container = ProviderContainer(
      overrides: [adminRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container
      ..listen(adminUsersProvider, (previous, next) {})
      ..listen(adminProductsProvider, (previous, next) {})
      ..listen(adminOrdersProvider, (previous, next) {});

    await container.read(adminUsersProvider.future);
    await container.read(adminProductsProvider.future);
    await container.read(adminOrdersProvider.future);
    expect(repository.calls, unorderedEquals(['users:1:', 'products:1:', 'orders:1:']));

    repository.calls.clear();
    container.read(adminSearchProvider.notifier).apply('  teapot  ');
    await container.read(adminUsersProvider.future);
    await container.read(adminProductsProvider.future);
    await container.read(adminOrdersProvider.future);
    expect(
      repository.calls,
      unorderedEquals(['users:1:teapot', 'products:1:teapot', 'orders:1:teapot']),
    );

    repository.calls.clear();
    await container.read(adminProductsProvider.notifier).loadMore();
    expect(repository.calls, ['products:2:teapot']);

    repository.calls.clear();
    container.read(adminSearchProvider.notifier).apply('teapot ');
    await container.read(adminUsersProvider.future);
    expect(repository.calls, isEmpty, reason: 'an unchanged search must not reload');
  });

  testWidgets('typing searches on the server after a pause, and clearing lists all',
      (tester) async {
    final repository = _RecordingAdminRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          adminRepositoryProvider.overrideWithValue(repository),
          appSettingsProvider.overrideWith(() => SettingsStub('en')),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AdminDashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.calls, contains('users:1:'));

    repository.calls.clear();
    await tester.enterText(find.byType(TextField), 'Tea');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'Teapot');
    await tester.pump(const Duration(milliseconds: 300));
    expect(repository.calls, isEmpty, reason: 'typing has not paused yet');

    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpAndSettle();
    expect(repository.calls, contains('users:1:Teapot'));
    expect(repository.calls.where((call) => call.endsWith(':Tea')), isEmpty);
    expect(find.text('Matched user'), findsOneWidget);

    repository.calls.clear();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(repository.calls, contains('users:1:'));
    expect(find.text('Matched user'), findsNothing);
  });
}

/// Records each list request as `list:page:search`; only a search returns
/// a user, and every products page claims there is another.
class _RecordingAdminRepository implements AdminRepository {
  final calls = <String>[];

  @override
  Future<PagedList<UserModel>> users({int page = 1, String search = ''}) async {
    calls.add('users:$page:$search');
    return PagedList([
      if (search.isNotEmpty)
        UserModel.fromJson(const {
          'id': 'user-1',
          'name': 'Matched',
          'lastname': 'user',
          'email': 'matched@example.com',
          'role': ['customer'],
        }),
    ]);
  }

  @override
  Future<PagedList<ProductModel>> products({int page = 1, String search = ''}) async {
    calls.add('products:$page:$search');
    return PagedList(const [], page: page, hasMore: true);
  }

  @override
  Future<PagedList<OrderModel>> orders({int page = 1, String search = ''}) async {
    calls.add('orders:$page:$search');
    return const PagedList([]);
  }

  @override
  Future<Map<String, dynamic>> stats() async => const {};

  @override
  Future<void> approveSeller(String userId) async {}

  @override
  Future<void> deleteProduct(String productId) async {}

  @override
  Future<void> setBanned(String userId, {required bool banned}) async {}
}
