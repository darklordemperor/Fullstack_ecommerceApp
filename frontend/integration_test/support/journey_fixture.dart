import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'shopping_steps.dart';

/// What a native journey prepares through the API before it opens the app:
/// accounts, products and orders on the disposable fixture.
class JourneyFixture {
  JourneyFixture._(this.l10n, this.api, this.shop);

  final AppLocalizations l10n;
  final Dio api;

  /// The fixture's shop, signed in.
  final Options shop;

  /// Tells this run's products and accounts from those of an earlier one.
  final runId = DateTime.now().microsecondsSinceEpoch.toString();

  /// Sets the app's language and signs every account of the phone out; both
  /// are put back after the test.
  static Future<JourneyFixture> start() async {
    expect(
      const bool.fromEnvironment('E2E_DISPOSABLE'),
      isTrue,
      reason: 'Run only against the disposable ecommerce-e2e Compose fixture.',
    );
    const language = String.fromEnvironment('E2E_LANGUAGE', defaultValue: 'en');
    const storage = FlutterSecureStorage();
    final settings = AppSettingsLocalDatasource();
    final previousSettings = await settings.load();
    // Keep the define explicit: analysis without E2E_LANGUAGE sees the default.
    // ignore: avoid_redundant_argument_values
    await settings.save(const AppSettingsState(languageCode: language));
    await storage.deleteAll();
    addTearDown(() async {
      await storage.deleteAll();
      await settings.save(previousSettings);
    });
    final api = Dio(ShoppingTest.httpOptions(ApiConstants.baseUrl));
    addTearDown(api.close);
    return ._(
      lookupAppLocalizations(const Locale(language)),
      api,
      await _signIn(api, 'seller@example.com'),
    );
  }

  static Future<Options> _signIn(Dio api, String email) async {
    final session = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>('/auth/login', data: {'email': email, 'password': 'abc12345'}),
    );
    return Options(headers: {'Authorization': 'Bearer ${session['token'] as String}'});
  }

  Future<Options> signIn(String email) => _signIn(api, email);

  Future<Map<String, dynamic>> read(String path, Options as) async =>
      apiPayload<Map<String, dynamic>>(await api.get<Object?>(path, options: as));

  /// Adds a product to the shop, which is deleted after the test.
  Future<String> addProduct(String name, {required int price, int stock = 10}) async {
    final product = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/products',
        data: {
          'name': name,
          'description': 'Isolated Android journey fixture.',
          'category': 'Home',
          'price': price,
          'stock': stock,
          'images': <String>[],
        },
        options: shop,
      ),
    );
    final id = product['id'] as String;
    addTearDown(() => api.delete<Object?>('/products/$id', options: shop));
    return id;
  }

  /// A new customer with an address, signed in on the API.
  Future<Options> register(String email) async {
    await api.post<Object?>(
      '/auth/register',
      data: {
        'name': 'Android',
        'lastname': 'Journey',
        'age': 30,
        'gender': 'Other',
        'email': email,
        'address': '1 Journey Road Bangkok',
        'password': 'abc12345',
        'confirm_password': 'abc12345',
        'accept_privacy_policy': true,
        'privacy_policy_version': privacyPolicyVersion,
      },
    );
    final customer = await signIn(email);
    await api.post<Object?>(
      '/users/me/addresses',
      data: {
        'recipient_name': 'Android Journey',
        'phone': '0812345678',
        'line1': '99 Sukhumvit Road',
        'line2': '',
        'subdistrict': 'Khlong Toei',
        'district': 'Khlong Toei',
        'province': 'Bangkok',
        'postal_code': '10110',
        'is_default': true,
      },
      options: customer,
    );
    return customer;
  }

  /// Buys one unit, pays for it and takes the order through [steps]. Returns
  /// the order's id.
  Future<String> buy(
    Options customer,
    String productId, {
    int points = 0,
    List<String> steps = const [],
  }) async {
    final checkout = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/cart/buy-now',
        data: {'product_id': productId, 'quantity': 1, if (points > 0) 'points': points},
        options: Options(headers: {...?customer.headers, 'Idempotency-Key': '$productId-$points'}),
      ),
    );
    await api.post<Object?>(
      '/payments/mock/confirm',
      data: {'reference': (checkout['payment'] as Map<String, dynamic>)['reference']},
      options: customer,
    );
    final orderId = (checkout['order_ids'] as List<dynamic>).single as String;
    for (final status in steps) {
      await api.put<Object?>(
        '/seller/orders/$orderId/fulfillment',
        data: {
          'status': status,
          if (status == 'shipped') ...{
            'tracking_carrier': 'Kerry',
            'tracking_number': 'KER-JOURNEY',
          },
        },
        options: shop,
      );
    }
    return orderId;
  }
}
