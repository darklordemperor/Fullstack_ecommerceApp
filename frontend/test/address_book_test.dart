import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/router/marketplace_routes.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/address/domain/entities/address_model.dart';
import 'package:ecommerce_frontend/features/address/domain/repositories/address_repository.dart';
import 'package:ecommerce_frontend/features/address/presentation/providers/address_provider.dart';
import 'package:ecommerce_frontend/features/address/presentation/screens/address_form_screen.dart';
import 'package:ecommerce_frontend/features/address/presentation/widgets/checkout_address_section.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/user_model.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/order/domain/entities/order_model.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/settle.dart';

const _home = AddressModel(
  id: 'home',
  recipientName: 'Ada Lovelace',
  phone: '0812345678',
  line1: '99/1 Sukhumvit Rd',
  subdistrict: 'Khlong Toei',
  district: 'Khlong Toei',
  province: 'Bangkok',
  postalCode: '10110',
  isDefault: true,
);

const _legacy = AddressModel(
  id: 'legacy',
  recipientName: 'Ada Lovelace',
  phone: '',
  line1: 'Old free-text address',
  needsReview: true,
);

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('address rules and models', () {
    test('phone normalization and validation mirror the API', () {
      expect(AddressRules.normalizePhone('+66 81-234-5678'), '0812345678');
      expect(AddressRules.normalizePhone('(02) 123 4567'), '021234567');
      expect(AddressRules.isValidPhone('081 234 5678'), isTrue);
      expect(AddressRules.isValidPhone('12345'), isFalse);
      expect(AddressRules.isValidPostalCode('10110'), isTrue);
      expect(AddressRules.isValidPostalCode('1011'), isFalse);
    });

    test('formats like the API and parses needs_review', () {
      final address = AddressModel.fromJson({
        'id': 'a1',
        'recipient_name': 'Ada',
        'phone': '',
        'line1': 'Bangkok',
        'is_default': true,
        'needs_review': true,
      });
      expect(address.needsReview, isTrue);
      expect(_home.formatted, '99/1 Sukhumvit Rd, Khlong Toei, Khlong Toei, Bangkok 10110');
      expect(_home.toDraft().toJson()['phone'], '0812345678');
    });

    test('checkout uses the chosen entry, else the default, else the first', () {
      const office = AddressModel(id: 'office', recipientName: 'Ada', phone: '', line1: 'Office');
      expect(resolveCheckoutAddress(const [office, _home], 'office')?.id, 'office');
      expect(resolveCheckoutAddress(const [office, _home], 'deleted')?.id, 'home');
      expect(resolveCheckoutAddress(const [office], null)?.id, 'office');
      expect(resolveCheckoutAddress(const [], null), isNull);
    });

    test('orders expose the shipping snapshot recipient and phone', () {
      final order = OrderModel.fromJson({
        'id': 'o1',
        'delivery_address': 'Bangkok',
        'shipping_address': {'recipient_name': 'Ada', 'phone': '0812345678', 'line1': 'Bangkok'},
      });
      expect(order.shippingRecipient, 'Ada');
      expect(order.shippingPhone, '0812345678');
      expect(OrderModel.fromJson({'id': 'o2'}).shippingRecipient, isEmpty);
    });
  });

  group('AddressBookScreen', () {
    testWidgets('lists the default first, flags entries needing review, and changes the default', (
      tester,
    ) async {
      final repository = _AddressRepository([_home, _legacy]);
      await _pumpRoute(tester, repository, const AddressBookRoute().location);

      expect(find.byKey(AppWidgetKeys.addressCard('home')), findsOneWidget);
      expect(find.text('Default'), findsOneWidget);
      expect(find.text('Add a phone number and full address details'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(AppWidgetKeys.addressCard('home'))).dy,
        lessThan(tester.getTopLeft(find.byKey(AppWidgetKeys.addressCard('legacy'))).dy),
      );

      await tester.tap(find.byKey(AppWidgetKeys.addressMenu('legacy')));
      await tester.pumpUntilSettled();
      await tester.tap(find.text('Set as default'));
      await tester.pumpUntilSettled();

      expect(repository.defaultedIds, ['legacy']);
      expect(
        tester.getTopLeft(find.byKey(AppWidgetKeys.addressCard('legacy'))).dy,
        lessThan(tester.getTopLeft(find.byKey(AppWidgetKeys.addressCard('home'))).dy),
      );
    });

    testWidgets('deletes only after confirmation', (tester) async {
      final repository = _AddressRepository([_home, _legacy]);
      await _pumpRoute(tester, repository, const AddressBookRoute().location);

      await tester.tap(find.byKey(AppWidgetKeys.addressMenu('legacy')));
      await tester.pumpUntilSettled();
      await tester.tap(find.text('Delete'));
      await tester.pumpUntilSettled();
      await tester.tap(find.text('Cancel'));
      await tester.pumpUntilSettled();
      expect(repository.deletedIds, isEmpty);

      await tester.tap(find.byKey(AppWidgetKeys.addressMenu('legacy')));
      await tester.pumpUntilSettled();
      await tester.tap(find.text('Delete'));
      await tester.pumpUntilSettled();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpUntilSettled();

      expect(repository.deletedIds, ['legacy']);
      expect(find.byKey(AppWidgetKeys.addressCard('legacy')), findsNothing);
      expect(find.text('Address deleted'), findsOneWidget);
    });

    testWidgets('shows the empty state for a new customer', (tester) async {
      await _pumpRoute(tester, _AddressRepository([]), const AddressBookRoute().location);
      expect(find.text('No saved addresses'), findsOneWidget);
      expect(find.byKey(AppWidgetKeys.addressAddButton), findsOneWidget);
    });
  });

  group('AddressFormScreen', () {
    testWidgets('validates locally before calling the API', (tester) async {
      final repository = _AddressRepository([]);
      await _pumpRoute(tester, repository, const AddressFormRoute().location);

      await _enter(tester, AppWidgetKeys.addressPhoneField, '12345');
      await _enter(tester, AppWidgetKeys.addressPostalCodeField, '101');
      await _tap(tester, AppWidgetKeys.addressSaveButton);

      expect(repository.created, isEmpty);
      await _scrollTo(tester, find.text('Enter a Thai phone number, e.g. 0812345678'), up: true);
      expect(find.text('Enter a Thai phone number, e.g. 0812345678'), findsOneWidget);
      expect(find.text('Required'), findsWidgets);
    });

    testWidgets('shows a server field error until the field is edited, then saves', (tester) async {
      final repository = _AddressRepository([])
        ..createFailure = _validationError({'phone': 'phone must be a Thai number'});
      await _pumpRoute(
        tester,
        repository,
        const AddressFormRoute().location,
        openFromHome: (context) => const AddressFormRoute().push<void>(context),
      );
      await _fillValid(tester);
      await _tap(tester, AppWidgetKeys.addressSaveButton);

      await _scrollTo(tester, find.byKey(AppWidgetKeys.addressPhoneField), up: true);
      expect(find.text('Enter a Thai phone number, e.g. 0812345678'), findsOneWidget);
      await tester.enterText(find.byKey(AppWidgetKeys.addressPhoneField), '0899999999');
      await tester.pump();
      expect(find.text('Enter a Thai phone number, e.g. 0812345678'), findsNothing);

      repository.createFailure = null;
      await _tap(tester, AppWidgetKeys.addressSaveButton);

      expect(repository.created.single.toJson()['phone'], '0899999999');
      expect(find.text('Home stub'), findsOneWidget, reason: 'saving returns to the previous page');
      expect(find.text('Address saved'), findsOneWidget);
    });

    testWidgets('edits an existing entry with its stored values', (tester) async {
      final repository = _AddressRepository([_home]);
      await _pumpRoute(tester, repository, const AddressFormRoute(id: 'home').location);

      expect(find.text('Edit address'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, '99/1 Sukhumvit Rd'), findsOneWidget);
      await _tap(tester, AppWidgetKeys.addressSaveButton);

      expect(find.text('Required'), findsNothing);
      expect(find.text('Enter a Thai phone number, e.g. 0812345678'), findsNothing);
      expect(find.text('Enter a 5-digit postal code'), findsNothing);
      expect(repository.updated.keys, ['home']);
      expect(repository.updated['home']!.isDefault, isTrue);
    });

    testWidgets('fits a 320px phone in Thai at 200% text', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pumpRoute(
        tester,
        _AddressRepository([]),
        const AddressFormRoute().location,
        locale: const Locale('th'),
        textScale: 2,
      );
      await _tap(tester, AppWidgetKeys.addressSaveButton);
      expect(tester.takeException(), isNull);
    });
  });

  group('CheckoutAddressSection', () {
    testWidgets('shows the default and switches to another entry from the sheet', (tester) async {
      await _pumpSection(tester, _AddressRepository([_home, _legacy]));

      expect(
        find.text('99/1 Sukhumvit Rd, Khlong Toei, Khlong Toei, Bangkok 10110'),
        findsOneWidget,
      );
      await tester.tap(find.text('Change'));
      await tester.pumpUntilSettled();
      expect(find.text('Choose a delivery address'), findsOneWidget);
      await tester.tap(find.byKey(AppWidgetKeys.checkoutAddressOption('legacy')));
      await tester.pumpUntilSettled();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(CheckoutAddressSection)),
      );
      expect(container.read(checkoutAddressSelectionProvider), 'legacy');
      expect(find.text('Old free-text address'), findsOneWidget);
      expect(find.text('Add a phone number and full address details'), findsOneWidget);
    });

    testWidgets('asks for an address when there is neither a book nor a legacy address', (
      tester,
    ) async {
      await _pumpSection(tester, _AddressRepository([]), legacyAddress: '');
      expect(find.text('Add a delivery address before placing your order.'), findsOneWidget);
      expect(find.text('Add address'), findsOneWidget);
    });

    testWidgets('accepts the legacy address and offers to save a full one', (tester) async {
      await _pumpSection(tester, _AddressRepository([]), legacyAddress: 'Legacy Bangkok');
      expect(find.text('Legacy Bangkok'), findsOneWidget);
      expect(
        find.text('Save it as a full address with a phone number for smoother delivery.'),
        findsOneWidget,
      );
    });
  });
}

Future<void> _pumpRoute(
  WidgetTester tester,
  AddressRepository repository,
  String location, {
  Future<void> Function(BuildContext context)? openFromHome,
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  final router = GoRouter(
    initialLocation: openFromHome == null ? location : '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => openFromHome?.call(context),
            child: const Text('Home stub'),
          ),
        ),
      ),
      $addressBookRoute,
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [addressRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp.router(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpUntilSettled();
  if (openFromHome != null) {
    await tester.tap(find.text('Home stub'));
    await tester.pumpUntilSettled();
  }
}

Future<void> _pumpSection(
  WidgetTester tester,
  AddressRepository repository, {
  String legacyAddress = 'Legacy text',
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        addressRepositoryProvider.overrideWithValue(repository),
        authProvider.overrideWith(() => _SignedIn(legacyAddress)),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: CheckoutAddressSection())),
      ),
    ),
  );
  await tester.pumpUntilSettled();
}

/// Scrolls the form until [finder] can be tapped; [up] for targets above the
/// current position. The address book page stays in the route stack beneath
/// the form, so the scrollable is scoped to the form.
Future<void> _scrollTo(WidgetTester tester, Finder finder, {bool up = false}) async {
  // scrollUntilVisible stops on hitTestable(), which also accepts widgets
  // just below the window, so drag until the widget is fully on screen.
  final form = find.descendant(
    of: find.byType(AddressFormScreen),
    matching: find.byType(Scrollable),
  );
  for (int attempt = 0; attempt < 30 && !_onScreen(tester, finder); attempt++) {
    await tester.drag(form.first, Offset(0, up ? 120 : -120));
    await tester.pumpUntilSettled();
  }
  expect(_onScreen(tester, finder), isTrue, reason: 'could not scroll $finder on screen');
}

Future<void> _enter(WidgetTester tester, Key key, String text) async {
  await _scrollTo(tester, find.byKey(key));
  await tester.enterText(find.byKey(key), text);
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await _scrollTo(tester, find.byKey(key));
  await tester.tap(find.byKey(key));
  await tester.pumpUntilSettled();
}

Future<void> _fillValid(WidgetTester tester) async {
  await _enter(tester, AppWidgetKeys.addressRecipientField, 'Ada Lovelace');
  await _enter(tester, AppWidgetKeys.addressPhoneField, '0812345678');
  await _enter(tester, AppWidgetKeys.addressLine1Field, '99/1 Sukhumvit Rd');
  await _enter(tester, AppWidgetKeys.addressSubdistrictField, 'Khlong Toei');
  await _enter(tester, AppWidgetKeys.addressDistrictField, 'Khlong Toei');
  await _enter(tester, AppWidgetKeys.addressProvinceField, 'Bangkok');
  await _enter(tester, AppWidgetKeys.addressPostalCodeField, '10110');
}

DioException _validationError(Map<String, String> fields) {
  final options = RequestOptions(path: '/users/me/addresses');
  return .badResponse(
    statusCode: 400,
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: 400,
      data: {'error': fields, 'code': 'validation_error'},
    ),
  );
}

class _SignedIn extends Auth {
  _SignedIn(this.legacyAddress);

  final String legacyAddress;

  @override
  AuthState build() => Authenticated(
    UserModel(
      id: 'u1',
      name: 'Ada',
      lastname: 'Lovelace',
      age: 30,
      gender: 'Other',
      email: 'ada@example.com',
      role: const ['customer'],
      address: legacyAddress,
    ),
  );
}

/// In-memory address book that mimics the API's default-first ordering.
class _AddressRepository implements AddressRepository {
  _AddressRepository(List<AddressModel> book) : _book = [...book];

  List<AddressModel> _book;
  DioException? createFailure;
  final List<AddressDraft> created = [];
  final Map<String, AddressDraft> updated = {};
  final List<String> defaultedIds = [];
  final List<String> deletedIds = [];

  List<AddressModel> get _ordered => [
    ..._book.where((address) => address.isDefault),
    ..._book.where((address) => !address.isDefault),
  ];

  @override
  Future<List<AddressModel>> list() async => _ordered;

  @override
  Future<AddressModel> create(AddressDraft draft) async {
    if (createFailure case final failure?) throw failure;
    created.add(draft);
    final address = AddressModel(
      id: 'new-${created.length}',
      recipientName: draft.recipientName,
      phone: AddressRules.normalizePhone(draft.phone),
      line1: draft.line1,
      isDefault: _book.isEmpty,
    );
    _book = [..._book, address];
    return address;
  }

  @override
  Future<AddressModel> update(String id, AddressDraft draft) async {
    updated[id] = draft;
    return _book.firstWhere((address) => address.id == id);
  }

  @override
  Future<List<AddressModel>> delete(String id) async {
    deletedIds.add(id);
    _book = _book.where((address) => address.id != id).toList();
    return _ordered;
  }

  @override
  Future<List<AddressModel>> setDefault(String id) async {
    defaultedIds.add(id);
    _book = [
      for (final address in _book)
        AddressModel(
          id: address.id,
          recipientName: address.recipientName,
          phone: address.phone,
          line1: address.line1,
          subdistrict: address.subdistrict,
          district: address.district,
          province: address.province,
          postalCode: address.postalCode,
          needsReview: address.needsReview,
          isDefault: address.id == id,
        ),
    ];
    return _ordered;
  }
}

/// Whether [finder]'s widget lies entirely inside the test window.
/// `hitTestable()` is not enough: the root view does not clip hit tests, so a
/// widget just below the window still counts as hit-testable.
bool _onScreen(WidgetTester tester, Finder finder) {
  if (finder.evaluate().isEmpty) return false;
  final rect = tester.getRect(finder.first);
  final window = tester.view.physicalSize / tester.view.devicePixelRatio;
  return rect.top >= 0 && rect.bottom <= window.height;
}
