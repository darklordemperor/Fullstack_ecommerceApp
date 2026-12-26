import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:ecommerce_frontend/features/admin/domain/entities/admin_user_status.dart';
import 'package:ecommerce_frontend/features/admin/domain/repositories/admin_repository.dart';
import 'package:ecommerce_frontend/features/admin/presentation/providers/admin_provider.dart';
import 'package:ecommerce_frontend/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/features/product/domain/entities/product_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/admin_moderation_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

void main() {
  test('listPageQuery sends a trimmed search only when there is one', () {
    expect(listPageQuery(2), isNot(contains('search')));
    expect(listPageQuery(1, search: '   '), isNot(contains('search')));
    expect(listPageQuery(1, search: ' teapot ')['search'], 'teapot');
  });

  test(
    'the admin lists ask the server for the search, from page 1, and keep it for load more',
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
    },
  );

  test('the users request sends status only when it narrows the list', () async {
    final queries = <Map<String, dynamic>>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            queries.add(options.queryParameters);
            handler.resolve(Response(requestOptions: options, data: {'data': <Object>[]}));
          },
        ),
      );
    addTearDown(dio.close);
    final repository = AdminRepositoryImpl(dio);
    await repository.users(status: .banned);
    await repository.users();
    expect(queries.first['status'], 'banned');
    expect(queries.last.containsKey('status'), isFalse);
  });

  test('the users list asks the server for the status, from page 1, and keeps it', () async {
    final repository = _RecordingAdminRepository();
    final container = ProviderContainer(
      overrides: [adminRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container.listen(adminUsersProvider, (previous, next) {});
    await container.read(adminUsersProvider.future);
    expect(repository.statuses, [AdminUserStatus.all]);

    container.read(adminUserStatusFilterProvider.notifier).select(.banned);
    await container.read(adminUsersProvider.future);
    expect(repository.calls.last, 'users:1:', reason: 'a new status starts at page 1');

    await container.read(adminUsersProvider.notifier).loadMore();
    expect(repository.calls.last, 'users:2:');
    expect(
      repository.statuses.reversed.take(2),
      everyElement(AdminUserStatus.banned),
      reason: 'Load more keeps the status',
    );

    final before = repository.calls.length;
    container.read(adminUserStatusFilterProvider.notifier).select(.banned);
    await container.read(adminUsersProvider.future);
    expect(repository.calls, hasLength(before), reason: 'the same status does not reload');
  });

  testWidgets('the status chips filter users on the server', (tester) async {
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
    await tester.pumpUntilSettled();
    final banned = find.byKey(AppWidgetKeys.adminUserStatus('banned'));
    expect(banned, findsOneWidget);
    await tester.tap(banned);
    await tester.pumpUntilSettled();
    expect(repository.statuses.last, AdminUserStatus.banned);
    expect(tester.widget<ChoiceChip>(banned).selected, isTrue);
  });

  testWidgets('typing searches on the server after a pause, and clearing lists all', (
    tester,
  ) async {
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
    await tester.pumpUntilSettled();
    expect(repository.calls, ['users:1:'], reason: 'the other lists load when their tab opens');

    repository.calls.clear();
    await tester.enterText(find.byType(TextField), 'Tea');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'Teapot');
    await tester.pump(const Duration(milliseconds: 120));
    expect(repository.calls, isEmpty, reason: 'typing has not paused yet');

    await tester.pump(const Duration(milliseconds: 40));
    await tester.pumpUntilSettled();
    expect(repository.calls, contains('users:1:Teapot'));
    expect(repository.calls.where((call) => call.endsWith(':Tea')), isEmpty);
    expect(find.text('Matched user'), findsOneWidget);

    repository.calls.clear();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpUntilSettled();
    expect(repository.calls, contains('users:1:'));
    expect(find.text('Matched user'), findsNothing);
  });
}

/// Records each list request as `list:page:search`; only a search returns
/// a user, and every products page claims there is another.
class _RecordingAdminRepository with EmptyAdminModerationMixin implements AdminRepository {
  final calls = <String>[];
  final statuses = <AdminUserStatus>[];

  @override
  Future<PagedList<UserModel>> users({
    int page = 1,
    String search = '',
    AdminUserStatus status = .all,
  }) async {
    calls.add('users:$page:$search');
    statuses.add(status);
    return PagedList([
      if (search.isNotEmpty)
        UserModel.fromJson(const {
          'id': 'user-1',
          'name': 'Matched',
          'lastname': 'user',
          'email': 'matched@example.com',
          'role': ['customer'],
        }),
    ], hasMore: true);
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
