import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_card.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_preview_body.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/product_purchase_bar.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/shopping_steps.dart';

/// Measures what a customer waits for: the start of the app, scrolling the
/// catalog and opening a product. It only reports numbers, since they depend
/// on the device; compare two versions on the same one. Run it in profile
/// mode against the disposable fixture, see docs/perf-log.md.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('start, catalog scroll and product page', (tester) async {
    expect(
      const bool.fromEnvironment('E2E_DISPOSABLE'),
      isTrue,
      reason: 'Run against the disposable fixture with E2E_DISPOSABLE=true.',
    );
    // Outside debug mode the test's typing only works once it asks for it.
    tester.testTextInput.register();
    const storage = FlutterSecureStorage();
    await storage.deleteAll();
    addTearDown(storage.deleteAll);
    final api = Dio(ShoppingTest.httpOptions(ApiConstants.baseUrl));
    await _fillCatalog(api);
    final numbers = <String, Object>{};
    binding.reportData = {'page_speed': numbers};

    // The first start signs in; the second one is the start measured.
    await tester.pumpWidget(const ProviderScope(child: ShopApp()));
    final signIn = find.byKey(AppWidgetKeys.loginSubmitButton);
    await ShoppingTest.waitFor(tester, signIn);
    await ShoppingTest.fillKey(tester, AppWidgetKeys.loginEmailField, 'test@example.com');
    await ShoppingTest.fillKey(tester, AppWidgetKeys.loginPasswordField, 'abc12345');
    await ShoppingTest.dismissKeyboard(tester);
    await tester.ensureVisible(signIn);
    await tester.tap(signIn);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
    await tester.pumpWidget(const SizedBox());
    imageCache
      ..clear()
      ..clearLiveImages();

    final traffic = _Traffic();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(dioProvider).interceptors.insert(0, traffic);
    final watch = Stopwatch()..start();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const ShopApp()),
    );
    final cards = find.byType(ProductCard);
    numbers['start_ms'] = await _until(tester, watch, cards);
    await _idle(tester);
    numbers
      ..['start_requests'] = traffic.requests
      ..['start_bytes'] = traffic.bytes;

    final page = find
        .descendant(of: find.byKey(AppWidgetKeys.homeScreen), matching: find.byType(Scrollable))
        .first;
    await binding.watchPerformance(() async {
      for (final distance in [-900.0, -900.0, -900.0, 900.0, 900.0, 900.0]) {
        await tester.fling(page, Offset(0, distance), 3000);
        await _idle(tester);
      }
    }, reportKey: 'catalog_scroll');
    numbers['catalog_image_memory_bytes'] = imageCache.currentSizeBytes;

    await tester.ensureVisible(cards.first);
    await _idle(tester);
    traffic.reset();
    watch
      ..reset()
      ..start();
    await tester.tap(cards.first);
    // The photo, name and price come from the card.
    numbers['product_first_ms'] = await _until(tester, watch, find.byType(ProductPreviewBody));
    watch.start();
    numbers['product_ms'] = await _until(tester, watch, find.byType(ProductPurchaseBar));
    await _idle(tester);
    numbers
      ..['product_requests'] = traffic.requests
      ..['product_bytes'] = traffic.bytes;
    final frames = binding.reportData!['catalog_scroll'] as Map<String, dynamic>;
    for (final key in [
      '90th_percentile_frame_build_time_millis',
      '90th_percentile_frame_rasterizer_time_millis',
      'missed_frame_build_budget_count',
      'missed_frame_rasterizer_budget_count',
      'frame_count',
    ]) {
      numbers['scroll_$key'] = frames[key] as Object;
    }
    debugPrint('E2E: page speed $numbers');
  }, tags: ['integration', 'real-backend']);
}

/// Milliseconds until [finder] matches.
Future<int> _until(WidgetTester tester, Stopwatch watch, Finder finder) async {
  while (finder.evaluate().isEmpty) {
    if (watch.elapsed > const Duration(seconds: 40)) fail('Never saw $finder');
    await tester.pump(const Duration(milliseconds: 4));
  }
  watch.stop();
  return watch.elapsedMilliseconds;
}

/// Lets requests, photos and animations finish.
Future<void> _idle(WidgetTester tester) async {
  for (int frame = 0; frame < 90; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Counts the API requests and the characters they answered.
class _Traffic extends Interceptor {
  int requests = 0;
  int bytes = 0;

  void reset() {
    requests = 0;
    bytes = 0;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    requests++;
    handler.next(options);
  }

  @override
  void onResponse(Response<Object?> response, ResponseInterceptorHandler handler) {
    bytes += jsonEncode(response.data).length;
    handler.next(response);
  }
}

final _random = math.Random(1);

/// Twenty products with their own detailed 1600 px photo.
Future<void> _fillCatalog(Dio api) async {
  final login = apiPayload<Map<String, dynamic>>(
    await api.post<Object?>(
      '/auth/login',
      data: {'email': 'seller@example.com', 'password': 'abc12345'},
    ),
  );
  final shop = Options(headers: {'Authorization': 'Bearer ${login['token']}'});
  for (int index = 0; index < 20; index++) {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (int shape = 0; shape < 400; shape++) {
      canvas.drawCircle(
        Offset(_random.nextDouble() * 1600, _random.nextDouble() * 1600),
        20 + _random.nextDouble() * 160,
        Paint()..color = Color(0xFF000000 | _random.nextInt(0x1000000)),
      );
    }
    final image = await recorder.endRecording().toImage(1600, 1600);
    final png = (await image.toByteData(format: .png))!;
    image.dispose();
    final uploaded = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/seller/images',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            Uint8List.sublistView(png),
            filename: 'photo.png',
            contentType: DioMediaType('image', 'png'),
          ),
        }),
        options: shop,
      ),
    );
    await api.post<Object?>(
      '/products',
      data: {
        'name': 'Speed lamp $index',
        'description': 'A lamp for measuring the pages. ' * 30,
        'category': 'Electronics',
        'price': 500,
        'stock': 10,
        'images': [uploaded['url']],
      },
      options: shop,
    );
  }
}
