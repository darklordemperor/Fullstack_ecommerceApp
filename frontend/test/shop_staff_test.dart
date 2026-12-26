import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/chat/presentation/providers/chat_provider.dart';
import 'package:ecommerce_frontend/features/profile/presentation/widgets/account_hub_sections.dart';
import 'package:ecommerce_frontend/features/seller/domain/entities/shop_staff.dart';
import 'package:ecommerce_frontend/features/seller/domain/repositories/shop_staff_repository.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/seller_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/providers/shop_staff_provider.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/seller_dashboard_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/shop_staff_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/screens/shop_work_screen.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_orders_tab.dart';
import 'package:ecommerce_frontend/features/seller/presentation/widgets/seller_stats_header.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/paged_fakes.dart';
import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

const _helper = UserModel(
  id: 'helper',
  name: 'Mali',
  lastname: 'Dee',
  age: 30,
  gender: 'Other',
  email: 'mali@example.com',
  role: ['customer'],
  emailVerified: true,
);

class _HelperAuth extends Auth {
  @override
  AuthState build() => const Authenticated(_helper);
}

ShopStaffMember _member(Set<StaffPermission> permissions, {bool active = true}) => ShopStaffMember(
  id: 's1',
  shopName: 'Lamp Shop',
  name: active ? 'Mali Dee' : '',
  email: 'mali@example.com',
  permissions: permissions,
  active: active,
);

class _Staff implements ShopStaffRepository {
  _Staff({this.work = const ShopWork()});

  ShopWork work;
  List<ShopStaffMember> people = [];
  final List<String> calls = [];

  @override
  Future<ShopWork> myWork() async {
    calls.add('myWork');
    return work;
  }

  @override
  Future<void> accept(String id) async {
    calls.add('accept $id');
    work = ShopWork(membership: _member({.orders}));
  }

  @override
  Future<void> leave(String id) async {
    calls.add('leave $id');
    work = const ShopWork();
  }

  @override
  Future<List<ShopStaffMember>> staff() async => people;

  @override
  Future<void> invite(String email, Set<StaffPermission> permissions) async {
    calls.add('invite $email ${permissions.map((permission) => permission.name).join(',')}');
    people = [_member(permissions, active: false)];
  }

  @override
  Future<void> setPermissions(String id, Set<StaffPermission> permissions) async =>
      calls.add('allow $id ${permissions.map((permission) => permission.name).join(',')}');

  @override
  Future<void> remove(String id) async {
    calls.add('remove $id');
    people = [];
  }

  @override
  Future<PagedList<StaffActivity>> activity({int page = 1}) async => PagedList([
    StaffActivity(
      id: 'a1',
      name: 'Mali Dee',
      action: 'order_updated',
      targetId: '65f000000000000012ab34cd',
      createdAt: .utc(2026, 12, 25, 8),
    ),
  ]);
}

Future<void> _pump(
  WidgetTester tester,
  _Staff staff,
  Widget page, {
  List<Override> more = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [shopStaffRepositoryProvider.overrideWithValue(staff), ...more],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: page,
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

void main() {
  final asHelper = authProvider.overrideWith(_HelperAuth.new);

  testWidgets('an invitation says what it allows and can be accepted', (tester) async {
    final staff = _Staff(
      work: ShopWork(
        invitations: [
          _member({.orders}, active: false),
        ],
      ),
    );
    await _pump(tester, staff, const ShopWorkScreen(), more: [asHelper]);
    expect(find.text('Lamp Shop invites you to help run the shop'), findsOneWidget);
    expect(find.text('You can work on: Orders and returns'), findsOneWidget);

    await tester.tap(find.text('Accept'));
    await tester.pumpUntilSettled();
    expect(staff.calls, contains('accept s1'));
    expect(find.text('You work for Lamp Shop'), findsOneWidget);
  });

  testWidgets('the account page shows staff only the shop pages they may use', (tester) async {
    final staff = _Staff(work: ShopWork(membership: _member({.customers})));
    await _pump(
      tester,
      staff,
      const Scaffold(body: SingleChildScrollView(child: AccountShoppingSection())),
      more: [asHelper, chatUnreadProvider.overrideWith((ref, side) => 0)],
    );
    expect(find.text('Work for a shop'), findsOneWidget);
    expect(find.text('Shop chats'), findsOneWidget);
    expect(find.text('Shop returns'), findsNothing);
    expect(find.text('Seller Dashboard'), findsOneWidget);
  });

  testWidgets('staff see only the tabs their permissions cover, and no revenue', (tester) async {
    final staff = _Staff(work: ShopWork(membership: _member({.orders})));
    await _pump(
      tester,
      staff,
      const SellerDashboardScreen(),
      more: [
        asHelper,
        sellerOrdersProvider.overrideWith(() => FixedSellerOrders(const [])),
        sellerStatsProvider.overrideWith(
          (ref) => throw StateError('staff must not ask for figures'),
        ),
      ],
    );
    expect(find.text('Lamp Shop'), findsOneWidget);
    expect(find.byType(Tab), findsOneWidget);
    expect(find.byType(SellerOrdersTab), findsOneWidget);
    expect(find.byType(SellerStatsHeader), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byTooltip('Shop staff'), findsNothing);
  });

  test('a seller is never asked about work for another shop', () async {
    final staff = _Staff(work: ShopWork(membership: _member({.orders})));
    final container = ProviderContainer.test(
      overrides: [
        shopStaffRepositoryProvider.overrideWithValue(staff),
        authProvider.overrideWith(SignedInAuthStub.new),
      ],
    );
    final work = await container.read(myShopWorkProvider.future);
    expect(work.membership, isNull);
    expect(staff.calls, isEmpty);
  });

  testWidgets('the owner invites, sees the open invitation and removes it', (tester) async {
    final staff = _Staff();
    await _pump(tester, staff, const ShopStaffScreen());
    await tester.tap(find.text('Invite staff'));
    await tester.pumpUntilSettled();
    await tester.enterText(find.byType(TextFormField), ' mali@example.com ');
    await tester.tap(find.text('Orders and returns'));
    await tester.pump();
    await tester.tap(find.text('Send invitation'));
    await tester.pumpUntilSettled();
    expect(staff.calls, contains('invite mali@example.com orders'));
    expect(find.textContaining('Invitation not accepted yet'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_remove_outlined));
    await tester.pumpUntilSettled();
    await tester.tap(find.text('Remove'));
    await tester.pumpUntilSettled();
    expect(staff.calls, contains('remove s1'));
    expect(find.byIcon(Icons.person_remove_outlined), findsNothing);
  });

  testWidgets('the activity names the person and the order', (tester) async {
    await _pump(tester, _Staff(), const ShopStaffScreen());
    await tester.tap(find.text('Activity'));
    await tester.pumpUntilSettled();
    expect(find.textContaining('#12AB34CD'), findsOneWidget);
    expect(find.textContaining('Mali Dee'), findsOneWidget);
  });
}
