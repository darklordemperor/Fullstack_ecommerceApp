import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/media/media_url.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/core/storage/session_token_datasource.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/core/widget/app_ui.dart';
import 'package:ecommerce_frontend/features/checkout/presentation/providers/checkout_flow_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/notifications_screen.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:ecommerce_frontend/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('real customer registration, stock validation, payment and order history', (
    tester,
  ) async {
    final previousHitTestPolicy = WidgetController.hitTestWarningShouldBeFatal;
    WidgetController.hitTestWarningShouldBeFatal = true;
    addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = previousHitTestPolicy);
    final originalErrorHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      debugPrint(details.toString());
      originalErrorHandler?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalErrorHandler);
    expect(
      const bool.fromEnvironment('E2E_DISPOSABLE'),
      isTrue,
      reason: 'Run only against the disposable ecommerce-e2e Compose fixture.',
    );
    const language = String.fromEnvironment('E2E_LANGUAGE', defaultValue: 'en');
    // A build flag: compared through a call, not as a constant expression.
    final thai = language.startsWith('th');
    String text(String en, String th) => thai ? th : en;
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
    final sellerLogin = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/auth/login',
        data: {'email': 'seller@example.com', 'password': 'abc12345'},
      ),
    );
    final seller = Options(headers: {'Authorization': 'Bearer ${sellerLogin['token'] as String}'});
    final runId = DateTime.now().microsecondsSinceEpoch.toString();
    final email = 'android$runId@example.com';
    final productName = 'Android journey headphones $runId';
    Map<String, Object> productBody(int stock) => {
      'name': productName,
      'description': 'Isolated Android shopping regression fixture.',
      'category': 'Electronics',
      'price': 1290,
      'stock': stock,
      'images': <String>[],
    };
    final product = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>('/products', data: productBody(3), options: seller),
    );
    final productId = product['id'] as String;
    addTearDown(() async {
      await api.delete<Object?>('/products/$productId', options: seller);
    });
    // A sold-out lamp the customer asks to hear about, and a speaker on a
    // running flash sale (25% off, 2 per customer). The sale starts a
    // minute ago so a device clock ahead of the server still sees it run.
    Map<String, Object> extraProduct(String name, int stock) => {
      'name': name,
      'description': 'Isolated Android journey fixture.',
      'category': 'Electronics',
      'price': 1290,
      'stock': stock,
      'images': <String>[],
    };
    final lampName = 'Android restock lamp $runId';
    final lampId =
        apiPayload<Map<String, dynamic>>(
              await api.post<Object?>(
                '/products',
                data: extraProduct(lampName, 0),
                options: seller,
              ),
            )['id']
            as String;
    addTearDown(() async {
      await api.delete<Object?>('/products/$lampId', options: seller);
    });
    final speakerName = 'Android flash speaker $runId';
    final speakerId =
        apiPayload<Map<String, dynamic>>(
              await api.post<Object?>(
                '/products',
                data: extraProduct(speakerName, 5),
                options: seller,
              ),
            )['id']
            as String;
    final saleStart = DateTime.now().toUtc().subtract(const Duration(minutes: 1));
    final saleId =
        apiPayload<Map<String, dynamic>>(
              await api.post<Object?>(
                '/seller/flash-sales',
                data: {
                  'product_id': speakerId,
                  'discount_percent': 25,
                  'quantity_limit': 5,
                  'per_customer_limit': 2,
                  'starts_at': saleStart.toIso8601String(),
                  'ends_at': saleStart.add(const Duration(hours: 1)).toIso8601String(),
                },
                options: seller,
              ),
            )['id']
            as String;
    addTearDown(() async {
      await api.post<Object?>('/seller/flash-sales/$saleId/cancel', options: seller);
      await api.delete<Object?>('/products/$speakerId', options: seller);
    });
    // The share sheet is native UI the test cannot tap; the receipt's real
    // bytes are recorded here instead of being handed to it.
    final receiptShare = RecordingFileShare();
    // A shop shipping fee puts delivery into every order total. The seed
    // seller is shared, so its profile is restored afterwards.
    final sellerProfile = apiPayload<Map<String, dynamic>>(
      await api.get<Object?>('/seller/profile', options: seller),
    );
    Map<String, Object?> profileBody(int feeSatang, int freeMinSatang) => {
      for (final field in const [
        'description',
        'logo_url',
        'banner_url',
        'location',
        'shipping_policy',
        'return_policy',
      ])
        field: sellerProfile[field] ?? '',
      'shipping_fee_satang': feeSatang,
      'free_shipping_min_satang': freeMinSatang,
    };
    const shippingFeeSatang = 4000;
    await api.put<Object?>(
      '/seller/profile',
      data: profileBody(shippingFeeSatang, 0),
      options: seller,
    );
    addTearDown(() async {
      await api.put<Object?>(
        '/seller/profile',
        data: profileBody(
          (sellerProfile['shipping_fee_satang'] as num?)?.toInt() ?? 0,
          (sellerProfile['free_shipping_min_satang'] as num?)?.toInt() ?? 0,
        ),
        options: seller,
      );
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fileShareGatewayProvider.overrideWithValue(receiptShare)],
        child: const ShopApp(),
      ),
    );
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
    await ShoppingTest.waitFor(
      tester,
      find.text(text("Don't have an account? Register", 'ยังไม่มีบัญชี? สมัครสมาชิก')),
    );
    await tester.tap(
      find.text(text("Don't have an account? Register", 'ยังไม่มีบัญชี? สมัครสมาชิก')),
    );
    await ShoppingTest.waitFor(tester, find.text(text('Create Account', 'สร้างบัญชี')));
    await ShoppingTest.fill(tester, text('Name', 'ชื่อ'), 'Android');
    await ShoppingTest.fill(tester, text('Lastname', 'นามสกุล'), 'Journey');
    await ShoppingTest.fill(tester, text('Age', 'อายุ'), '30');
    await ShoppingTest.fill(
      tester,
      text('Delivery address', 'ที่อยู่จัดส่ง'),
      '123 Bangkok Thailand',
    );
    await ShoppingTest.fill(tester, text('Email', 'อีเมล'), email);
    await ShoppingTest.fill(tester, text('Password', 'รหัสผ่าน'), 'abc12345');
    await ShoppingTest.fill(tester, text('Confirm Password', 'ยืนยันรหัสผ่าน'), 'abc12345');
    await ShoppingTest.waitForKeyboard(
      tester,
      ShoppingTest.labelled(text('Confirm Password', 'ยืนยันรหัสผ่าน')),
      'native keyboard',
    );
    await binding.convertFlutterSurfaceToImage();
    await tester.pump();
    await ShoppingTest.screenshot(tester, binding, 'registration-keyboard');
    await ShoppingTest.dismissKeyboard(tester);
    // Registration requires accepting the current privacy policy.
    final privacy = find.descendant(
      of: find.byKey(AppWidgetKeys.registerPrivacyCheckbox),
      matching: find.byType(Checkbox),
    );
    await ShoppingTest.reveal(tester, privacy);
    await tester.tap(privacy);
    await ShoppingTest.settle(tester);
    expect(tester.widget<Checkbox>(privacy).value, isTrue);
    final register = find.widgetWithText(ElevatedButton, text('Create account', 'สร้างบัญชี'));
    await ShoppingTest.reveal(tester, register);
    await tester.tap(register);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
    final token = await storage.read(key: StorageKeys.token);
    expect(token, isNotNull);
    api.options.headers['Authorization'] = 'Bearer ${token as String}';
    final me = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/users/me'));
    expect(me['email'], email);
    final consents = (me['consents'] as List<dynamic>? ?? const [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    expect(
      consents.where(
        (consent) =>
            consent['purpose'] == 'privacy_policy' &&
            consent['granted'] == true &&
            consent['version'] == privacyPolicyVersion,
      ),
      hasLength(1),
      reason: 'registration should record the accepted privacy policy',
    );
    debugPrint('E2E: registration persisted with policy consent; native keyboard verified');
    // A default address-book entry; checkout delivers elsewhere below.
    await api.post<Object?>(
      '/users/me/addresses',
      data: {
        'recipient_name': 'Android Home',
        'phone': '0812345678',
        'line1': '99 Sukhumvit Road',
        'line2': '',
        'subdistrict': 'Khlong Toei',
        'district': 'Khlong Toei',
        'province': 'Bangkok',
        'postal_code': '10110',
        'is_default': true,
      },
    );

    // Verify the new account's email with the code mailed to it over SMTP.
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
    final verifyNow = find.byKey(AppWidgetKeys.profileVerifyEmailButton);
    await ShoppingTest.waitFor(tester, verifyNow);
    await ShoppingTest.reveal(tester, verifyNow);
    await tester.tap(verifyNow);
    final sendCode = find.byKey(AppWidgetKeys.verifyEmailSendButton);
    await ShoppingTest.waitFor(tester, sendCode);
    await ShoppingTest.reveal(tester, sendCode);
    await tester.tap(sendCode);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.verifyEmailCodeField));
    final verificationCode = await ShoppingTest.mailedCode(tester, email, 'Verify your email');
    await ShoppingTest.fillKey(tester, AppWidgetKeys.verifyEmailCodeField, verificationCode);
    await ShoppingTest.dismissKeyboard(tester);
    final submitCode = find.byKey(AppWidgetKeys.verifyEmailSubmitButton);
    await ShoppingTest.reveal(tester, submitCode);
    await tester.tap(submitCode);
    // Back on the profile, which no longer offers verification.
    await ShoppingTest.waitUntil(
      tester,
      () => find.byType(ProfileScreen).evaluate().isNotEmpty && verifyNow.evaluate().isEmpty,
      'verified profile',
    );
    final verified = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/users/me'));
    expect(verified['email_verified'], isTrue);
    await ShoppingTest.screenshot(tester, binding, 'email-verified');

    // Upload a profile photo from a PNG file on the device. Photo access
    // is real (granted by the runner); only the system picker, native UI
    // the test cannot tap, hands back that file.
    expect(
      await Permission.photos.status.isGranted,
      isTrue,
      reason: 'the runner grants READ_MEDIA_IMAGES before the journey',
    );
    final photo = await ShoppingTest.devicePhoto();
    ImagePickerPlatform.instance = DevicePhotoPicker(photo.path);
    final editProfile = find.byKey(AppWidgetKeys.profileEditButton);
    await ShoppingTest.reveal(tester, editProfile);
    await tester.tap(editProfile);
    final photoButton = find.byKey(AppWidgetKeys.profilePhotoButton);
    await tester.scrollUntilVisible(
      photoButton,
      -160,
      scrollable: find
          .descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable))
          .first,
    );
    await ShoppingTest.settle(tester);
    await tester.tap(photoButton);
    String? storedPhoto;
    await ShoppingTest.waitApi(tester, () async {
      final me = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/users/me'));
      storedPhoto = me['profile_image'] as String?;
      return storedPhoto?.isNotEmpty ?? false;
    }, 'profile photo stored');
    final served = await api.get<List<int>>(
      resolveMediaUrl(storedPhoto ?? '', apiBaseUrl: api.options.baseUrl),
      options: Options(responseType: .bytes),
    );
    expect(served.statusCode, 200);
    expect(served.headers.value('content-type'), startsWith('image/'));
    expect(served.data, isNotEmpty, reason: 'the stored photo is served back');
    await ShoppingTest.waitFor(
      tester,
      find.descendant(of: find.byType(ProfileScreen), matching: find.byType(AppProductImage)),
    );
    await ShoppingTest.screenshot(tester, binding, 'profile-photo');
    debugPrint('E2E: profile photo uploaded from a device file, stored and served');
    // The profile is a tab root: leave it through the bottom bar.
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navHomeTab);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
    debugPrint('E2E: email verified with the code mailed over SMTP');

    // A running flash sale: the home rail, the product's banner and the
    // cart price it at 25% off with the regular price struck through.
    final rail = find.byKey(AppWidgetKeys.flashSaleRail);
    await ShoppingTest.waitFor(tester, rail);
    final saleCard = find.descendant(
      of: rail,
      matching: find.byKey(AppWidgetKeys.productCard(speakerId)),
    );
    await ShoppingTest.reveal(tester, saleCard);
    await tester.tap(saleCard);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.flashSaleBanner));
    expect(find.textContaining('967.50'), findsWidgets);
    expect(find.text('-25%'), findsOneWidget);
    final addSale = find.byKey(AppWidgetKeys.productAddToCartButton);
    await ShoppingTest.reveal(tester, addSale);
    await tester.tap(addSale);
    await ShoppingTest.waitFor(tester, find.text(text('Added to cart', 'เพิ่มลงตะกร้าแล้ว')));
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.navCartTab));
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navCartTab);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.cartLineCheckbox('$speakerId:')));
    expect(find.textContaining('967.50'), findsOneWidget);
    expect(find.textContaining('1,290.00'), findsOneWidget);
    expect(find.text(text('Flash sale', 'แฟลชเซล')), findsOneWidget);
    final saleCart = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/cart'));
    final saleLine = Map<String, dynamic>.from((saleCart['items'] as List<dynamic>).single as Map);
    expect((saleLine['price_satang'], saleLine['regular_price_satang']), (96750, 129000));
    expect(saleLine['flash_sale_id'], saleId);
    await ShoppingTest.screenshot(tester, binding, 'flash-sale-cart');
    // Leave the cart empty for the checkout below.
    await tester.tap(find.byTooltip(text('Remove', 'ลบ')));
    await ShoppingTest.waitApi(tester, () async {
      final cart = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/cart'));
      return (cart['items'] as List<dynamic>? ?? const []).isEmpty;
    }, 'flash sale line removed');
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navHomeTab);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
    debugPrint('E2E: flash sale rail, banner and cart price verified');

    // Back in stock: ask to hear about the sold-out lamp, restock it as
    // the seller, and open it from the notification the worker sends.
    final lampCard = find.byKey(AppWidgetKeys.productCard(lampId));
    await ShoppingTest.reveal(tester, lampCard);
    await tester.tap(lampCard);
    final notify = find.byKey(AppWidgetKeys.productRestockNotifyButton);
    await ShoppingTest.waitFor(tester, notify);
    await ShoppingTest.reveal(tester, notify);
    await tester.tap(notify);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.productRestockCancelButton));
    await api.put<Object?>('/products/$lampId', data: extraProduct(lampName, 4), options: seller);
    await ShoppingTest.waitApi(tester, () async {
      final page = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/notifications'));
      final notes = page['items'] as List<dynamic>? ?? const [];
      return notes.any(
        (note) =>
            (note as Map)['type'] == 'back_in_stock' &&
            (note['data'] as Map?)?['product_id'] == lampId,
      );
    }, 'back-in-stock notification');
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.navNotificationsTab));
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navNotificationsTab);
    // Scoped to the tiles: the home grid behind the route also shows the name.
    final lampNote = find.descendant(
      of: find.byType(NotificationTile),
      matching: find.textContaining(lampName),
    );
    await ShoppingTest.waitFor(tester, lampNote);
    await tester.tap(lampNote.first);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.productAddToCartButton));
    expect(find.byKey(AppWidgetKeys.productRestockNotifyButton), findsNothing);
    await ShoppingTest.screenshot(tester, binding, 'back-in-stock');
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.settle(tester);
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navHomeTab);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
    debugPrint('E2E: back-in-stock alert notified within the sweep and opened the product');

    // The home feed and detail screen use the real product API.
    final card = find.byKey(AppWidgetKeys.productCard(productId));
    await ShoppingTest.waitFor(tester, card);
    await ShoppingTest.reveal(tester, card);
    await tester.tap(card);
    final add = find.byKey(AppWidgetKeys.productAddToCartButton);
    await ShoppingTest.waitFor(tester, add);

    // Ask the seller a public question with the native keyboard.
    final question = text(
      'Does it come with a carrying case?',
      'มีกระเป๋าสำหรับพกพามาให้ด้วยไหมครับ',
    );
    final ask = find.byKey(AppWidgetKeys.productAskQuestionButton);
    await ShoppingTest.reveal(tester, ask);
    await tester.tap(ask);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.productTextEntryField));
    await ShoppingTest.fillKey(tester, AppWidgetKeys.productTextEntryField, question);
    await ShoppingTest.waitForKeyboard(
      tester,
      find.byKey(AppWidgetKeys.productTextEntryField),
      'question keyboard',
    );
    await ShoppingTest.dismissKeyboard(tester);
    await tester.ensureVisible(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await ShoppingTest.settle(tester);
    await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await ShoppingTest.waitForSent(tester, AppWidgetKeys.productTextEntryField, question);
    final asked = apiPayload<List<dynamic>>(
      await api.get<Object?>('/products/$productId/questions'),
    );
    expect(asked.map((entry) => (entry as Map)['question']), contains(question));
    await ShoppingTest.reveal(tester, find.text(question));
    await ShoppingTest.screenshot(tester, binding, 'product-question');
    debugPrint('E2E: product question asked with the native keyboard and stored');

    // Chat with the shop from the product page, then reply from the chat.
    final chatButton = find.byKey(AppWidgetKeys.productChatWithShopButton);
    await ShoppingTest.waitFor(tester, chatButton);
    await ShoppingTest.reveal(tester, chatButton);
    await tester.tap(chatButton);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.productTextEntryField));
    final firstChat = text(
      'Hi! Is the lamp warm white?',
      'สวัสดีครับ โคมไฟเป็นแสงวอร์มไวท์ไหมครับ',
    );
    await ShoppingTest.fillKey(tester, AppWidgetKeys.productTextEntryField, firstChat);
    await ShoppingTest.dismissKeyboard(tester);
    await tester.ensureVisible(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await ShoppingTest.settle(tester);
    await tester.tap(find.byKey(AppWidgetKeys.productTextEntrySubmit));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.chatComposerField));
    await ShoppingTest.waitFor(tester, find.text(firstChat));
    final followUp = text('And does it fit a 2 m cable?', 'ใช้กับสายยาว 2 เมตรได้ไหมครับ');
    await ShoppingTest.fillKey(tester, AppWidgetKeys.chatComposerField, followUp);
    await ShoppingTest.waitForKeyboard(
      tester,
      find.byKey(AppWidgetKeys.chatComposerField),
      'chat keyboard',
    );
    await tester.tap(find.byKey(AppWidgetKeys.chatSendButton));
    await ShoppingTest.waitForSent(tester, AppWidgetKeys.chatComposerField, followUp);
    final chats = apiPayload<List<dynamic>>(await api.get<Object?>('/conversations'));
    expect(chats, hasLength(1));
    final chatId = (chats.single as Map)['id'] as String;
    final chatMessages = apiPayload<Map<String, dynamic>>(
      await api.get<Object?>('/conversations/$chatId/messages'),
    );
    final bodies = (chatMessages['items'] as List<dynamic>)
        .map((message) => (message as Map)['body'])
        .toList();
    expect(bodies, [firstChat, followUp]);
    expect(((chatMessages['items'] as List<dynamic>).first as Map)['product_id'], productId);
    await ShoppingTest.dismissKeyboard(tester);

    // While the chat is open, a shop reply arrives over the live event
    // stream: well within the 5 s the old poll could take.
    final liveReply = text('Warm white, yes.', 'ใช่ครับ แสงวอร์มไวท์');
    final replySentAt = DateTime.now();
    await api.post<Object?>(
      '/conversations/$chatId/messages',
      data: {'body': liveReply},
      options: seller,
    );
    await ShoppingTest.waitFor(tester, find.text(liveReply));
    final replyDelay = DateTime.now().difference(replySentAt);
    expect(replyDelay, lessThan(const Duration(seconds: 4)), reason: 'live, not polled');
    debugPrint('E2E: the shop reply appeared live after ${replyDelay.inMilliseconds} ms');
    await ShoppingTest.screenshot(tester, binding, 'shop-chat');
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, add);
    debugPrint('E2E: chat started from the product page and a reply sent from the composer');
    await ShoppingTest.reveal(tester, add);
    await tester.tap(add);
    await ShoppingTest.waitFor(tester, find.text(text('Added to cart', 'เพิ่มลงตะกร้าแล้ว')));
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.navCartTab));
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navCartTab);
    final line = find.byKey(AppWidgetKeys.cartLineCheckbox('$productId:'));
    await ShoppingTest.waitFor(tester, line);
    final checkout = find.byKey(AppWidgetKeys.cartCheckoutButton);
    expect(tester.widget<FilledButton>(checkout).onPressed, isNull);
    await tester.tap(find.byTooltip(text('Increase quantity', 'เพิ่มจำนวน')));
    await ShoppingTest.waitCartQuantity(tester, api, 2);
    debugPrint('E2E: cart update persisted with quantity 2');
    await tester.tap(line);
    await tester.pump();
    await tester.tap(checkout);
    final placeOrder = find.byKey(AppWidgetKeys.checkoutPlaceOrderButton);
    await ShoppingTest.waitFor(tester, placeOrder);

    // Add a second address from checkout and deliver there, not to the default.
    final addressCard = find.byKey(AppWidgetKeys.checkoutAddressCard);
    final changeAddress = find.descendant(
      of: addressCard,
      matching: find.widgetWithText(TextButton, text('Change', 'เปลี่ยน')),
    );
    await ShoppingTest.waitFor(
      tester,
      find.descendant(of: addressCard, matching: find.text('Android Home')),
    );
    await ShoppingTest.reveal(tester, changeAddress);
    await tester.tap(changeAddress);
    final addInSheet = find.byIcon(Icons.add_location_alt_outlined);
    await ShoppingTest.waitFor(tester, addInSheet);
    // On shorter phones (CI's Pixel 7) at large text the sheet's actions
    // start below its visible part.
    await tester.ensureVisible(addInSheet.last);
    await ShoppingTest.settle(tester);
    await tester.tap(addInSheet.last);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.addressRecipientField));
    for (final (field, value) in [
      (AppWidgetKeys.addressRecipientField, 'Android Office'),
      (AppWidgetKeys.addressPhoneField, '0898765432'),
      (AppWidgetKeys.addressLine1Field, '1 Rama IV Road'),
      (AppWidgetKeys.addressSubdistrictField, 'Lumphini'),
      (AppWidgetKeys.addressDistrictField, 'Pathum Wan'),
      (AppWidgetKeys.addressProvinceField, 'Bangkok'),
      (AppWidgetKeys.addressPostalCodeField, '10330'),
    ]) {
      await ShoppingTest.fillKey(tester, field, value);
    }
    await ShoppingTest.waitForKeyboard(
      tester,
      find.byKey(AppWidgetKeys.addressPostalCodeField),
      'address form keyboard',
    );
    await ShoppingTest.screenshot(tester, binding, 'address-form-keyboard');
    await ShoppingTest.dismissKeyboard(tester);
    final saveAddress = find.byKey(AppWidgetKeys.addressSaveButton);
    await ShoppingTest.reveal(tester, saveAddress);
    await tester.tap(saveAddress);
    await ShoppingTest.waitFor(tester, placeOrder);
    final book = apiPayload<List<dynamic>>(await api.get<Object?>('/users/me/addresses'))
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    // Registration's free-text address became an entry to review; the
    // default set through the API stays the default.
    expect(
      book.map((entry) => entry['recipient_name']),
      unorderedEquals(['Android Journey', 'Android Home', 'Android Office']),
    );
    expect(
      book.singleWhere((entry) => entry['recipient_name'] == 'Android Journey')['needs_review'],
      isTrue,
    );
    expect(
      book.singleWhere((entry) => entry['is_default'] == true)['recipient_name'],
      'Android Home',
    );
    final office = book.singleWhere((entry) => entry['recipient_name'] == 'Android Office');
    final officeId = office['id'] as String;
    await ShoppingTest.reveal(tester, changeAddress);
    await tester.tap(changeAddress);
    final officeOption = find.byKey(AppWidgetKeys.checkoutAddressOption(officeId));
    await ShoppingTest.waitFor(tester, officeOption);
    // At large text the third entry starts below the sheet's visible part.
    await tester.ensureVisible(officeOption);
    await ShoppingTest.settle(tester);
    await tester.tap(officeOption);
    await ShoppingTest.waitFor(
      tester,
      find.descendant(of: addressCard, matching: find.text('Android Office')),
    );
    // The quote shows the shop's fee, not "free".
    final shippingRow = find.byKey(AppWidgetKeys.checkoutShippingRow);
    await ShoppingTest.reveal(tester, shippingRow);
    await ShoppingTest.waitFor(
      tester,
      find.descendant(of: shippingRow, matching: find.textContaining('40')),
    );
    await ShoppingTest.screenshot(tester, binding, 'checkout-address-shipping');
    debugPrint('E2E: address added from checkout and chosen; shipping fee quoted');

    await ShoppingTest.fill(tester, text('Shop voucher', 'โค้ดร้านค้า'), 'INVALID');
    await ShoppingTest.waitForKeyboard(
      tester,
      ShoppingTest.labelled(text('Shop voucher', 'โค้ดร้านค้า')),
      'checkout keyboard',
    );
    await ShoppingTest.screenshot(tester, binding, 'checkout-keyboard');
    await ShoppingTest.fill(tester, text('Shop voucher', 'โค้ดร้านค้า'), '');
    await ShoppingTest.dismissKeyboard(tester);

    // Simulate stock changing after the customer opened the cart.
    await api.put<Object?>('/products/$productId', data: productBody(1), options: seller);
    // Placing the order waits for the shipping quote.
    await ShoppingTest.waitUntil(
      tester,
      () => tester.widget<FilledButton>(placeOrder).onPressed != null,
      'shipping quote',
    );
    await tester.tap(placeOrder);
    final container = ProviderScope.containerOf(tester.element(placeOrder));
    await ShoppingTest.waitUntil(
      tester,
      () => container.read(checkoutFlowProvider).errorSerial > 0,
      'stock validation error',
    );
    await ShoppingTest.waitUntil(
      tester,
      () => tester.widget<FilledButton>(placeOrder).onPressed != null,
      'checkout failure recovery',
    );
    expect(apiPayload<List<dynamic>?>(await api.get<Object?>('/orders')), anyOf(isNull, isEmpty));
    await ShoppingTest.waitFor(
      tester,
      find.textContaining(text('Not enough stock is available.', 'สินค้าในสต็อกไม่เพียงพอ')),
    );
    await ShoppingTest.waitCartQuantity(tester, api, 2);
    final rejectedProduct = apiPayload<Map<String, dynamic>>(
      await ShoppingTest.productNow(api, productId),
    );
    expect(rejectedProduct['stock'], 1);
    debugPrint('E2E: stock rejection created no orders and preserved cart');

    await api.put<Object?>('/products/$productId', data: productBody(3), options: seller);
    await tester.tap(placeOrder);
    await ShoppingTest.waitFor(tester, find.text(text('Order Details', 'รายละเอียดคำสั่งซื้อ')));
    expect(
      find.textContaining(text('Not enough stock is available.', 'สินค้าในสต็อกไม่เพียงพอ')),
      findsNothing,
    );
    await ShoppingTest.waitFor(tester, find.byType(RefreshIndicator));
    final orders = apiPayload<List<dynamic>>(await api.get<Object?>('/orders'));
    expect(orders, hasLength(1));
    final order = Map<String, dynamic>.from(orders.single as Map);
    expect(order['payment_status'], 'paid');
    expect(order['status'], 'paid');
    expect(order['shipping_cost_satang'], shippingFeeSatang);
    expect(order['total_satang'], 258000 + shippingFeeSatang);
    final shipTo = Map<String, dynamic>.from(order['shipping_address'] as Map);
    expect(shipTo['address_id'], officeId);
    expect(shipTo['recipient_name'], 'Android Office');
    expect(shipTo['postal_code'], '10330');
    final orderId = order['id'] as String;
    await ShoppingTest.reveal(tester, find.byKey(AppWidgetKeys.orderShippingRow));
    await ShoppingTest.reveal(tester, find.byKey(AppWidgetKeys.orderLine(orderId, 0)));
    final detail = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/orders/$orderId'));
    final items = detail['items'] as List<dynamic>;
    expect((items.single as Map)['quantity'], 2);
    expect((items.single as Map)['product_id'], productId);
    final finalProduct = apiPayload<Map<String, dynamic>>(
      await ShoppingTest.productNow(api, productId),
    );
    expect(finalProduct['stock'], 1);
    final cart = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/cart'));
    expect(cart['items'], anyOf(isNull, isEmpty));
    await ShoppingTest.screenshot(tester, binding, 'paid-order');

    // The PDF receipt downloads over the device's network stack; only the
    // native share sheet is replaced by the recording gateway.
    final receipt = find.byKey(AppWidgetKeys.orderReceiptButton);
    // The payment message sits over the bottom of the order until it times out.
    await ShoppingTest.waitUntil(
      tester,
      () => find.byType(SnackBar).evaluate().isEmpty,
      'payment message dismissal',
    );
    await ShoppingTest.reveal(tester, receipt);
    await tester.tap(receipt);
    await ShoppingTest.waitUntil(tester, () => receiptShare.files.isNotEmpty, 'receipt shared');
    final shared = receiptShare.files.single;
    expect(shared.name, 'receipt-$orderId.pdf');
    expect(shared.mimeType, 'application/pdf');
    expect(ascii.decode(shared.bytes.sublist(0, 5)), '%PDF-');
    expect(shared.bytes.length, greaterThan(100000), reason: 'the Prompt fonts are embedded');
    debugPrint('E2E: PDF receipt downloaded (${shared.bytes.length} bytes) and handed to sharing');
    debugPrint(
      'E2E: one paid order with shipping in the total, the chosen address snapshot, '
      'exact items, stock 1 and empty cart verified',
    );

    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.text(text('My Orders', 'คำสั่งซื้อของฉัน')));
    final shortId = '#${orderId.substring(orderId.length - 8)}';
    await ShoppingTest.waitFor(tester, find.text(shortId));
    await ShoppingTest.screenshot(tester, binding, 'order-history');
    await tester.tap(find.text(shortId));
    await ShoppingTest.waitFor(tester, find.byType(RefreshIndicator));
    await ShoppingTest.reveal(tester, find.byKey(AppWidgetKeys.orderLine(orderId, 0)));
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.text(text('My Orders', 'คำสั่งซื้อของฉัน')));
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.navAccountTab));
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
    await ShoppingTest.tapProfileLogout(tester);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.loginSubmitButton));

    // The shop's side of the chat: the seller signs in, sees the customer's
    // two messages as unread on the Account tab, and answers from Shop chats.
    await tester.enterText(find.byKey(AppWidgetKeys.loginEmailField), 'seller@example.com');
    await tester.enterText(find.byKey(AppWidgetKeys.loginPasswordField), 'abc12345');
    await tester.tap(find.byKey(AppWidgetKeys.loginSubmitButton));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
    await ShoppingTest.waitFor(tester, ShoppingTest.accountBadge('2'));
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
    await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountShopChatsButton);
    final shopTile = find.byKey(AppWidgetKeys.conversationTile(chatId));
    await ShoppingTest.waitFor(tester, shopTile);
    await tester.tap(shopTile);
    await ShoppingTest.waitFor(tester, find.text(followUp));
    final shopReply = text(
      'Yes, warm white, and a 2 m cable fits.',
      'ใช่ครับ แสงวอร์มไวท์ ใช้สาย 2 เมตรได้ครับ',
    );
    await ShoppingTest.fillKey(tester, AppWidgetKeys.chatComposerField, shopReply);
    await ShoppingTest.waitForKeyboard(
      tester,
      find.byKey(AppWidgetKeys.chatComposerField),
      'shop chat keyboard',
    );
    await tester.tap(find.byKey(AppWidgetKeys.chatSendButton));
    await ShoppingTest.waitForSent(tester, AppWidgetKeys.chatComposerField, shopReply);
    await ShoppingTest.dismissKeyboard(tester);
    await ShoppingTest.screenshot(tester, binding, 'shop-chat-seller');
    final sellerUnread = apiPayload<Map<String, dynamic>>(
      await api.get<Object?>('/seller/conversations/unread', options: seller),
    );
    expect(sellerUnread['unread'], 0, reason: 'opening the chat marked it read for the shop');
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, shopTile);
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
    await ShoppingTest.waitUntil(
      tester,
      () => ShoppingTest.accountBadge('2').evaluate().isEmpty,
      'the shop badge to clear',
    );
    await ShoppingTest.tapProfileLogout(tester);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
    debugPrint('E2E: the shop read the unread chat from Shop chats and answered it');

    // Reset the password with the mailed code, then sign in with the new
    // one; the old password no longer works.
    const newPassword = 'reset2468x';
    final forgot = find.byKey(AppWidgetKeys.loginForgotPasswordButton);
    await ShoppingTest.reveal(tester, forgot);
    await tester.tap(forgot);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.forgotEmailField));
    await ShoppingTest.fillKey(tester, AppWidgetKeys.forgotEmailField, email);
    await ShoppingTest.dismissKeyboard(tester);
    final sendReset = find.byKey(AppWidgetKeys.forgotSendCodeButton);
    await ShoppingTest.reveal(tester, sendReset);
    await tester.tap(sendReset);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.forgotCodeField));
    final resetCode = await ShoppingTest.mailedCode(tester, email, 'Password reset code');
    await ShoppingTest.fillKey(tester, AppWidgetKeys.forgotCodeField, resetCode);
    await ShoppingTest.fillKey(tester, AppWidgetKeys.forgotNewPasswordField, newPassword);
    await ShoppingTest.fillKey(tester, AppWidgetKeys.forgotConfirmPasswordField, newPassword);
    await ShoppingTest.dismissKeyboard(tester);
    final resetPassword = find.byKey(AppWidgetKeys.forgotResetButton);
    await ShoppingTest.reveal(tester, resetPassword);
    await tester.tap(resetPassword);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
    final oldPassword = await api.post<Object?>(
      '/auth/login',
      data: {'email': email, 'password': 'abc12345'},
      options: Options(validateStatus: (_) => true),
    );
    expect(oldPassword.statusCode, 401, reason: 'the reset replaces the old password');
    debugPrint('E2E: password reset with the mailed code; the old password is refused');

    await tester.enterText(find.byKey(AppWidgetKeys.loginEmailField), email);
    await tester.enterText(find.byKey(AppWidgetKeys.loginPasswordField), newPassword);
    await tester.tap(find.byKey(AppWidgetKeys.loginSubmitButton));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));

    // The shop's answer waits as one unread message on the Account tab and
    // its Chats row; reading it clears both.
    await ShoppingTest.waitFor(tester, ShoppingTest.accountBadge('1'));
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
    await ShoppingTest.waitFor(
      tester,
      find.descendant(of: find.byKey(AppWidgetKeys.accountChatsButton), matching: find.text('1')),
    );
    await ShoppingTest.tapProfileRow(tester, AppWidgetKeys.accountChatsButton);
    final customerTile = find.byKey(AppWidgetKeys.conversationTile(chatId));
    await ShoppingTest.waitFor(tester, customerTile);
    await tester.tap(customerTile);
    await ShoppingTest.waitFor(tester, find.text(shopReply));

    // Report the shop's message with a long press, then block the chat (the
    // shop can no longer write) and unblock it.
    await tester.longPress(find.text(shopReply));
    final reportSubmit = find.byKey(AppWidgetKeys.reportSubmit);
    await ShoppingTest.waitFor(tester, reportSubmit);
    final spam = find.byKey(AppWidgetKeys.reportReason('spam'));
    await tester.ensureVisible(spam);
    await ShoppingTest.settle(tester);
    await tester.tap(spam);
    await ShoppingTest.settle(tester);
    await tester.ensureVisible(reportSubmit);
    await ShoppingTest.settle(tester);
    await tester.tap(reportSubmit);
    await ShoppingTest.waitFor(
      tester,
      find.text(text('Thanks. Our team will review it.', 'ขอบคุณ ทีมงานจะตรวจสอบรายงานนี้')),
    );
    await tester.tap(find.byKey(AppWidgetKeys.chatMenuButton));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.chatBlockMenuItem));
    await tester.tap(find.byKey(AppWidgetKeys.chatBlockMenuItem));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.chatBlockConfirmButton));
    await tester.tap(find.byKey(AppWidgetKeys.chatBlockConfirmButton));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.chatBlockedBanner));
    expect(find.byKey(AppWidgetKeys.chatComposerField), findsNothing);
    final refusedSend = await api.post<Object?>(
      '/conversations/$chatId/messages',
      data: {'body': 'Are you still there?'},
      options: seller.copyWith(validateStatus: (_) => true),
    );
    expect(refusedSend.statusCode, 403, reason: 'a blocked chat refuses the shop');
    await ShoppingTest.screenshot(tester, binding, 'chat-blocked');
    // The report's message sits over the bottom of the screen until it times
    // out; the Unblock button is below it.
    await ShoppingTest.waitUntil(
      tester,
      () => find.byType(SnackBar).evaluate().isEmpty,
      'report message dismissal',
    );
    await tester.tap(find.byKey(AppWidgetKeys.chatUnblockButton));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.chatComposerField));
    debugPrint(
      'E2E: the shop message was reported by long press; the chat was blocked and unblocked',
    );

    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, customerTile);
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
    await ShoppingTest.waitUntil(
      tester,
      () => ShoppingTest.accountBadge('1').evaluate().isEmpty,
      'the chat badge to clear',
    );
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navHomeTab);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
    debugPrint(
      'E2E: the customer saw the unread reply badge, read the reply and the badge cleared',
    );

    // Two unpaid buy-now orders whose mock payment is never confirmed: the
    // app pays one again and cancels the other.
    final reloginToken = await storage.read(key: StorageKeys.token);
    api.options.headers['Authorization'] = 'Bearer ${reloginToken!}';
    await api.put<Object?>('/products/$productId', data: productBody(5), options: seller);
    Future<String> unpaidOrder(String purpose) async {
      final result = apiPayload<Map<String, dynamic>>(
        await api.post<Object?>(
          '/cart/buy-now',
          data: {'product_id': productId, 'quantity': 1},
          options: Options(headers: {'Idempotency-Key': 'android-$purpose-$runId'}),
        ),
      );
      return (result['order_ids'] as List<dynamic>).single as String;
    }

    final payLaterId = await unpaidOrder('pay-again');
    final cancelId = await unpaidOrder('cancel');
    for (final id in [payLaterId, cancelId]) {
      final unpaid = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/orders/$id'));
      expect(unpaid['status'], 'pending_payment');
      expect(unpaid['payment_status'], 'pending');
      expect(unpaid['shipping_cost_satang'], shippingFeeSatang);
    }
    Future<int> stock() async =>
        (apiPayload<Map<String, dynamic>>(await ShoppingTest.productNow(api, productId))['stock']
                as num)
            .toInt();

    final reservedStock = await stock();
    String shortOf(String id) => '#${id.substring(id.length - 8)}';

    // Orders sit in the account tab.
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
    final history = find.byKey(AppWidgetKeys.accountOrdersButton);
    await ShoppingTest.waitFor(tester, history);
    await ShoppingTest.reveal(tester, history);
    await tester.tap(history);
    await ShoppingTest.waitFor(tester, find.text(shortId));

    await ShoppingTest.openOrder(tester, shortOf(payLaterId));
    final payAgain = find.byKey(AppWidgetKeys.orderPayAgainButton);
    await ShoppingTest.waitFor(tester, payAgain);
    await ShoppingTest.reveal(tester, payAgain);
    await ShoppingTest.screenshot(tester, binding, 'unpaid-order');
    await tester.tap(payAgain);
    await ShoppingTest.waitOrder(
      tester,
      api,
      payLaterId,
      (order) => order['payment_status'] == 'paid' && order['status'] == 'paid',
      'paid after pay-again',
    );
    await ShoppingTest.waitUntil(tester, () => payAgain.evaluate().isEmpty, 'paid order');
    expect(await stock(), reservedStock, reason: 'paying keeps the reserved unit sold');
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.text(text('My Orders', 'คำสั่งซื้อของฉัน')));
    debugPrint('E2E: pay-again paid the unpaid order through the app');

    await ShoppingTest.openOrder(tester, shortOf(cancelId));
    final cancelOrder = find.byKey(AppWidgetKeys.orderCancelButton);
    await ShoppingTest.waitFor(tester, cancelOrder);
    await ShoppingTest.reveal(tester, cancelOrder);
    await tester.tap(cancelOrder);
    final confirmCancel = find.byKey(AppWidgetKeys.orderCancelConfirmButton);
    await ShoppingTest.waitFor(tester, confirmCancel);
    await tester.tap(confirmCancel);
    await ShoppingTest.waitOrder(
      tester,
      api,
      cancelId,
      (order) => order['status'] == 'cancelled',
      'cancelled',
    );
    await ShoppingTest.waitUntil(tester, () => cancelOrder.evaluate().isEmpty, 'cancelled order');
    expect(await stock(), reservedStock + 1, reason: 'cancelling releases the reserved unit');
    await ShoppingTest.screenshot(tester, binding, 'cancelled-order');
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.text(text('My Orders', 'คำสั่งซื้อของฉัน')));
    debugPrint('E2E: cancel released the unpaid order stock through the app');

    // Load more against the real API: 20 newer orders fill page 1, so the
    // journey's first orders move to page 2 until Load more fetches it.
    await api.put<Object?>('/products/$productId', data: productBody(40), options: seller);
    final newerIds = <String>[];
    for (var i = 0; i < ApiConstants.listPageSize; i++) {
      newerIds.add(await unpaidOrder('page-$i'));
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
    final ordersList = find.byType(Scrollable).first;
    await tester.fling(ordersList, const Offset(0, 500), 1500);
    await ShoppingTest.waitFor(tester, find.text(shortOf(newerIds.last)));
    final firstOrder = find.text(shortId, skipOffstage: false);
    expect(firstOrder, findsNothing, reason: 'the first order is on page 2');
    final loadMore = find.byKey(AppWidgetKeys.loadMoreButton);
    await tester.scrollUntilVisible(loadMore, 240, scrollable: ordersList, maxScrolls: 150);
    await ShoppingTest.settle(tester);
    await ShoppingTest.screenshot(tester, binding, 'orders-load-more');
    await tester.tap(loadMore);
    // Page 2 is the last: the button goes once it is appended below, where
    // the lazy list builds it only when scrolled to.
    await ShoppingTest.waitUntil(tester, () => loadMore.evaluate().isEmpty, 'page 2 appended');
    await tester.scrollUntilVisible(
      find.text(shortId),
      240,
      scrollable: ordersList,
      maxScrolls: 150,
    );
    expect(
      find.text(shortOf(payLaterId), skipOffstage: false),
      findsOneWidget,
      reason: 'page 2 is appended',
    );
    debugPrint('E2E: Load more fetched page 2 of 23 orders from the real API');

    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.navAccountTab));
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));

    // Paid orders that have not shipped are open: deleting is refused and
    // the account stays.
    await ShoppingTest.deleteAccountFromProfile(tester, newPassword);
    await ShoppingTest.waitFor(
      tester,
      find.text(
        text(
          'Finish or cancel open orders and refund requests first.',
          'กรุณาจัดการคำสั่งซื้อและคำขอคืนเงินที่ยังค้างอยู่ก่อน',
        ),
      ),
    );
    expect((await api.get<Object?>('/users/me')).statusCode, 200);
    await ShoppingTest.screenshot(tester, binding, 'delete-account-refused');
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
    debugPrint('E2E: account deletion refused while orders are open');

    // A refund return end to end: the shop delivers the order paid again above
    // customer asks for the return in the app, the shop approves, the
    // customer records the parcel in the app, then the shop receives it and
    // puts the unit back in stock. (The first order is on page 2 by now.) The shop signs in again because its
    // first access token has expired by now.
    final shopLogin = apiPayload<Map<String, dynamic>>(
      await api.post<Object?>(
        '/auth/login',
        data: {'email': 'seller@example.com', 'password': 'abc12345'},
      ),
    );
    final shop = Options(headers: {'Authorization': 'Bearer ${shopLogin['token'] as String}'});
    for (final step in [
      {'status': 'processing'},
      {'status': 'shipped', 'tracking_carrier': 'Kerry', 'tracking_number': 'KER-E2E-1'},
      {'status': 'delivered'},
    ]) {
      await api.put<Object?>('/seller/orders/$payLaterId/fulfillment', data: step, options: shop);
    }
    final stockBeforeReturn =
        apiPayload<Map<String, dynamic>>(await ShoppingTest.productNow(api, productId))['stock']
            as int;
    // The account tab is still scrolled to Delete account at its bottom, and
    // its rows are built lazily: scroll back up to Orders.
    final orderHistory = find.byKey(AppWidgetKeys.accountOrdersButton);
    await tester.scrollUntilVisible(
      orderHistory,
      -160,
      scrollable: find
          .descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable))
          .first,
    );
    await tester.ensureVisible(orderHistory);
    await ShoppingTest.settle(tester);
    await tester.tap(orderHistory);
    // The 20 newer unpaid orders keep this one on page 2: load it, then open it.
    await ShoppingTest.waitFor(tester, find.text(shortOf(newerIds.last)));
    await tester.scrollUntilVisible(loadMore, 240, scrollable: ordersList, maxScrolls: 150);
    await ShoppingTest.settle(tester);
    await tester.tap(loadMore);
    await ShoppingTest.waitUntil(tester, () => loadMore.evaluate().isEmpty, 'page 2 appended');
    final returnedRow = find.text(shortOf(payLaterId));
    await tester.scrollUntilVisible(returnedRow, 240, scrollable: ordersList, maxScrolls: 150);
    await ShoppingTest.settle(tester);
    await tester.tap(returnedRow);
    await ShoppingTest.waitFor(tester, find.byType(RefreshIndicator));
    final returnButton = find.byKey(AppWidgetKeys.orderReturnButton);
    await ShoppingTest.reveal(tester, returnButton);
    await tester.tap(returnButton);
    // The form starts on a refund for damage, which is what this parcel is.
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.returnSubmit));
    await ShoppingTest.screenshot(tester, binding, 'return-request');
    await tester.ensureVisible(find.byKey(AppWidgetKeys.returnSubmit));
    await ShoppingTest.settle(tester);
    await tester.tap(find.byKey(AppWidgetKeys.returnSubmit));
    final waiting = find.text(text('Waiting for the shop', 'รอร้านตรวจสอบ'));
    await ShoppingTest.waitFor(tester, find.text(text('Returns', 'การคืนสินค้า')));
    final requested = apiPayload<List<dynamic>>(await api.get<Object?>('/returns'));
    final returnId = (requested.single as Map)['id'] as String;
    expect((requested.single as Map)['order_id'], payLaterId);
    final returnedOrder = apiPayload<Map<String, dynamic>>(
      await api.get<Object?>('/orders/$payLaterId'),
    );
    expect((requested.single as Map)['refund_satang'], returnedOrder['total_satang']);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.returnCard(returnId)));
    expect(waiting, findsOneWidget);

    await api.post<Object?>(
      '/seller/returns/$returnId/approve',
      data: {'note': 'Send it to 1 Shop Road, Bangkok 10110'},
      options: shop,
    );
    await tester.drag(find.byType(RefreshIndicator).first, const Offset(0, 400));
    final shipBack = find.byKey(AppWidgetKeys.returnAction(returnId, 'ship-back'));
    await ShoppingTest.waitFor(tester, shipBack);
    await ShoppingTest.reveal(tester, shipBack);
    await tester.tap(shipBack);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.returnCarrierField));
    await ShoppingTest.fillKey(tester, AppWidgetKeys.returnCarrierField, 'Flash');
    await ShoppingTest.fillKey(tester, AppWidgetKeys.returnTrackingField, 'FL-E2E-2');
    await ShoppingTest.waitForKeyboard(
      tester,
      find.byKey(AppWidgetKeys.returnTrackingField),
      'return tracking keyboard',
    );
    await ShoppingTest.dismissKeyboard(tester);
    await tester.tap(find.byKey(AppWidgetKeys.returnDialogSubmit));
    await ShoppingTest.waitFor(
      tester,
      find.text(text('On its way back', 'กำลังส่งคืน')).hitTestable(),
    );
    final shippedBack = Map<String, dynamic>.from(
      apiPayload<List<dynamic>>(await api.get<Object?>('/returns')).single as Map,
    );
    expect(shippedBack['status'], 'shipped_back');
    expect(shippedBack['return_tracking'], 'FL-E2E-2');

    await api.post<Object?>('/seller/returns/$returnId/received', options: shop);
    await api.post<Object?>('/seller/returns/$returnId/restock', options: shop);
    final restockAgain = await api.post<Object?>(
      '/seller/returns/$returnId/restock',
      options: Options(headers: shop.headers, validateStatus: (_) => true),
    );
    expect(restockAgain.statusCode, 409, reason: 'a return is restocked once');
    final stockAfterReturn =
        apiPayload<Map<String, dynamic>>(await ShoppingTest.productNow(api, productId))['stock']
            as int;
    expect(stockAfterReturn, stockBeforeReturn + 1, reason: 'the returned unit is sellable');
    await tester.drag(find.byType(RefreshIndicator).first, const Offset(0, 400));
    await ShoppingTest.waitFor(
      tester,
      find.text(text('Refund under review', 'กำลังตรวจสอบการคืนเงิน')),
    );
    await ShoppingTest.screenshot(tester, binding, 'return-refund-review');
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.byType(RefreshIndicator));
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.text(text('My Orders', 'คำสั่งซื้อของฉัน')));
    await tester.tap(find.byTooltip(text('Back', 'ย้อนกลับ')));
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
    debugPrint('E2E: refund return requested, shipped back in the app, received and restocked');

    await ShoppingTest.tapProfileLogout(tester);
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
    expect(await storage.read(key: StorageKeys.token), isNull);
    expect(tester.takeException(), isNull);
    debugPrint('E2E: order history navigation and new-account login/logout passed');

    // A customer with no open orders deletes the account from the app:
    // the session ends and its token and password stop working.
    final leaverEmail = 'android-leaver$runId@example.com';
    final public = Dio(ShoppingTest.httpOptions(ApiConstants.baseUrl));
    addTearDown(public.close);
    await public.post<Object?>(
      '/auth/register',
      data: {
        'name': 'Android',
        'lastname': 'Leaver',
        'age': 30,
        'gender': 'Other',
        'email': leaverEmail,
        'address': '1 Leaver Road Bangkok',
        'password': 'abc12345',
        'confirm_password': 'abc12345',
        'accept_privacy_policy': true,
        'privacy_policy_version': privacyPolicyVersion,
      },
    );
    await tester.enterText(find.byKey(AppWidgetKeys.loginEmailField), leaverEmail);
    await tester.enterText(find.byKey(AppWidgetKeys.loginPasswordField), 'abc12345');
    await tester.tap(find.byKey(AppWidgetKeys.loginSubmitButton));
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
    final leaverToken = await storage.read(key: StorageKeys.token);
    expect(leaverToken, isNotNull);
    await ShoppingTest.tapTab(tester, AppWidgetKeys.navAccountTab);
    await ShoppingTest.waitFor(tester, find.byType(ProfileScreen));
    await ShoppingTest.deleteAccountFromProfile(tester, 'abc12345');
    await ShoppingTest.waitFor(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
    final deleted = find.text(text('Your account was deleted.', 'ลบบัญชีของคุณแล้ว'));
    await ShoppingTest.waitFor(tester, deleted);
    await ShoppingTest.screenshot(tester, binding, 'account-deleted');
    expect(await storage.read(key: StorageKeys.token), isNull);
    final oldToken = await public.get<Object?>(
      '/users/me',
      options: Options(
        headers: {'Authorization': 'Bearer ${leaverToken ?? ''}'},
        validateStatus: (_) => true,
      ),
    );
    expect(oldToken.statusCode, 401, reason: 'a deleted account rejects its tokens');
    final oldLogin = await public.post<Object?>(
      '/auth/login',
      data: {'email': leaverEmail, 'password': 'abc12345'},
      options: Options(validateStatus: (_) => true),
    );
    expect(oldLogin.statusCode, 401, reason: 'a deleted account cannot sign in');
    expect(tester.takeException(), isNull);
    debugPrint('E2E: account deleted from the app; its token and password are refused');
    expect(
      ShoppingTest.screenReaderFindings,
      isEmpty,
      reason: ShoppingTest.screenReaderFindings.join('\n'),
    );
    debugPrint('E2E: screen reader audit passed on every captured screen');
  }, tags: ['integration', 'real-backend']);
}

abstract final class ShoppingTest {
  /// Bounded timeouts: a request that never answers fails the step instead
  /// of holding the journey.
  static BaseOptions httpOptions(String baseUrl) => BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
    sendTimeout: const Duration(seconds: 30),
  );

  /// Pumps until no frame is scheduled, for at most about 3 s, without
  /// failing. Unlike pumpAndSettle (10 min by default) it tolerates a
  /// screen that never goes still, such as a loading image's spinner on a
  /// slow CI emulator, which held the journey for 20 minutes there.
  static Future<void> settle(WidgetTester tester) async {
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (!tester.binding.hasScheduledFrame) return;
    }
  }

  static Future<void> waitUntil(
    WidgetTester tester,
    bool Function() condition,
    // Described only on timeout: a finder describes its last evaluation,
    // whose elements may be gone once a route above them was pushed.
    Object description,
  ) async {
    for (var attempt = 0; attempt < 400; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      if (condition()) {
        await settle(tester);
        expect(tester.takeException(), isNull);
        return;
      }
    }
    fail('Timed out waiting for $description');
  }

  static Future<void> waitFor(WidgetTester tester, Finder finder) =>
      waitUntil(tester, () => finder.evaluate().isNotEmpty, finder);

  /// Taps a bottom tab. The floating tab bar slides away while a page
  /// scrolls down, so a short drag down on the page brings it back first.
  static Future<void> tapTab(WidgetTester tester, Key tab) async {
    final finder = find.byKey(tab);
    await waitFor(tester, finder);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    if (tester.getRect(finder).bottom > screen.height) {
      await tester.dragFrom(Offset(screen.width / 2, screen.height / 2), const Offset(0, 120));
      await settle(tester);
    }
    await tester.tap(finder);
  }

  /// Waits until [value] has left the input with [fieldKey] (the dialog
  /// closed or the composer was cleared, which happen only once the server
  /// took it) and shows elsewhere. find.text also matches the input itself,
  /// so waiting for the text alone could pass while the request was in flight.
  static Future<void> waitForSent(WidgetTester tester, Key fieldKey, String value) => waitUntil(
    tester,
    () =>
        find.descendant(of: find.byKey(fieldKey), matching: find.text(value)).evaluate().isEmpty &&
        find.text(value).evaluate().isNotEmpty,
    'sent text "$value"',
  );

  /// Logout sits below the account actions on the profile; its lazy list
  /// builds the button only once it is scrolled near.
  static Future<void> tapProfileLogout(WidgetTester tester) async {
    final logout = find.byKey(AppWidgetKeys.profileLogoutButton);
    // Checkout, pay-again and cancel notifications sit over the bottom of
    // the profile until they time out.
    await waitUntil(
      tester,
      () => find.byType(SnackBar).evaluate().isEmpty,
      'notification dismissal',
    );
    await tester.scrollUntilVisible(
      logout,
      160,
      scrollable: find
          .descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable))
          .first,
    );
    await tester.ensureVisible(logout);
    await ShoppingTest.settle(tester);
    await tester.tap(logout);
  }

  /// The unread badge on the Account tab showing [count].
  static Finder accountBadge(String count) =>
      find.descendant(of: find.byKey(AppWidgetKeys.navAccountTab), matching: find.text(count));

  /// Scrolls the profile's lazy list to the row with [key] and opens it.
  static Future<void> tapProfileRow(WidgetTester tester, Key key) async {
    final row = find.byKey(key);
    await tester.scrollUntilVisible(
      row,
      160,
      scrollable: find
          .descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable))
          .first,
    );
    await tester.ensureVisible(row);
    await ShoppingTest.settle(tester);
    await tester.tap(row);
  }

  static Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 160, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(finder);
    await ShoppingTest.settle(tester);
  }

  /// Opens Delete account from the profile, confirms with [password] and
  /// submits.
  static Future<void> deleteAccountFromProfile(WidgetTester tester, String password) async {
    final open = find.byKey(AppWidgetKeys.profileDeleteAccountButton);
    await tester.scrollUntilVisible(
      open,
      160,
      scrollable: find
          .descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable))
          .first,
    );
    await waitUntil(
      tester,
      () => find.byType(SnackBar).evaluate().isEmpty,
      'notification dismissal',
    );
    await tester.ensureVisible(open);
    await ShoppingTest.settle(tester);
    await tester.tap(open);
    await waitFor(tester, find.byKey(AppWidgetKeys.deleteAccountPasswordField));
    await fillKey(tester, AppWidgetKeys.deleteAccountPasswordField, password);
    await ShoppingTest.dismissKeyboard(tester);
    final confirm = find.byKey(AppWidgetKeys.deleteAccountConfirmCheckbox);
    await reveal(tester, confirm);
    await tester.tap(confirm);
    await ShoppingTest.settle(tester);
    final submit = find.byKey(AppWidgetKeys.deleteAccountSubmitButton);
    await reveal(tester, submit);
    await tester.tap(submit);
  }

  /// Polls the API through [check] until it holds.
  static Future<void> waitApi(
    WidgetTester tester,
    Future<bool> Function() check,
    String description,
  ) async {
    for (var attempt = 0; attempt < 100; attempt++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (await check()) {
        expect(tester.takeException(), isNull);
        return;
      }
    }
    fail('Timed out waiting for $description');
  }

  /// A 64x64 PNG (brand red with a teal centre), built ahead of time rather
  /// than rendered with dart:ui: CI emulators rasterize in software, where
  /// encoding an image in the test can stall.
  static const _photoPng =
      'iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAIAAAAlC+aJAAAAoUlEQVR42u3ZyQ3AIAwF0d9Q'
      '7imN1uguLbA4eGEkn6N5N2Krv0/qEQAAAAAAAAAAAACzz7U2MhEBg+nmDLmkGzLkW79vkG/6'
      'PkNB6pcNilO/ZrgP8Gv9gkHR6mcNNwGO1U8ZrgEcrh83AAAAAAAAAAAAAOA5nQLAL2UAQPqt'
      'BIutGID0u9EK2+kK94EiF5oKN7IiV0oO3QAAAAAAAACAhPMBq6ABSj8AmSkAAAAASUVORK5C'
      'YII=';

  /// [_photoPng] written to the app's temp directory on the device.
  static Future<File> devicePhoto() async {
    final file = File('${Directory.systemTemp.path}/android-journey-photo.png');
    await file.writeAsBytes(base64Decode(_photoPng), flush: true);
    return file;
  }

  /// The newest 6-digit code mailed to [to] under [subject], read from the
  /// fixture's capture mailbox (Mailpit) at E2E_MAILBOX_URL. The backend
  /// delivered it over real SMTP.
  static Future<String> mailedCode(WidgetTester tester, String to, String subject) async {
    const mailbox = String.fromEnvironment('E2E_MAILBOX_URL');
    expect(mailbox, isNotEmpty, reason: 'pass E2E_MAILBOX_URL, the fixture mailbox');
    final client = Dio(httpOptions(mailbox));
    try {
      for (var attempt = 0; attempt < 75; attempt++) {
        await tester.pump(const Duration(milliseconds: 200));
        final search = await client.get<Map<String, dynamic>>(
          '/api/v1/search',
          queryParameters: {'query': 'to:"$to" subject:"$subject"'},
        );
        final messages = search.data?['messages'] as List<dynamic>? ?? const [];
        if (messages.isNotEmpty) {
          final id = (messages.first as Map<String, dynamic>)['ID'] as String;
          final message = await client.get<Map<String, dynamic>>('/api/v1/message/$id');
          final body = message.data?['Text'] as String? ?? '';
          if (RegExp(r'\b(\d{6})\b').firstMatch(body)?.group(1) case final code?) {
            return code;
          }
        }
      }
    } finally {
      client.close();
    }
    fail('No "$subject" code reached $to');
  }

  /// The text field labelled [label].
  static Finder labelled(String label) => find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.labelText == label,
  );

  /// Waits for the native keyboard over [field]. A freshly booted emulator's
  /// IME can miss the first request (seen once on CI at registration), so
  /// after each 15 s without it the field is tapped to ask again; three
  /// requests fail the test. Retries are logged so a slow IME is visible.
  /// Unfocuses and waits until the keyboard has closed. Scrolling to a button
  /// while it was still closing let the list re-lay out afterwards and drop
  /// the button before the tap (seen on the password reset at 200% text).
  static Future<void> dismissKeyboard(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await waitUntil(tester, () => tester.view.viewInsets.bottom == 0, 'the keyboard to close');
  }

  static Future<void> waitForKeyboard(WidgetTester tester, Finder field, String description) async {
    const requests = 3;
    for (var request = 1; request <= requests; request++) {
      for (var tick = 0; tick < 150; tick++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        if (tester.view.viewInsets.bottom > 0) {
          if (request > 1) debugPrint('E2E: $description shown after request $request');
          await settle(tester);
          return;
        }
      }
      if (request == requests) break;
      debugPrint('E2E: $description not shown after request $request; asking again');
      await tester.tap(field.first);
    }
    fail('Timed out waiting for $description after $requests requests');
  }

  static Future<void> fill(WidgetTester tester, String label, String value) async {
    final field = labelled(label);
    await reveal(tester, field);
    await tester.enterText(field, value);
    await ShoppingTest.settle(tester);
    expect(tester.takeException(), isNull);
  }

  static Future<void> fillKey(WidgetTester tester, Key key, String value) async {
    final field = find.byKey(key);
    await reveal(tester, field);
    await tester.enterText(field, value);
    await ShoppingTest.settle(tester);
    expect(tester.takeException(), isNull);
  }

  /// Opens an order from My Orders by its short number.
  static Future<void> openOrder(WidgetTester tester, String shortId) async {
    final row = find.text(shortId);
    await waitFor(tester, row);
    await reveal(tester, row);
    await tester.tap(row);
    await waitFor(tester, find.byType(RefreshIndicator));
  }

  /// The product as it is now. The API keeps a public answer for 5 seconds per
  /// address, so a repeated read could still show the stock before a change.
  static Future<Response<Object?>> productNow(Dio api, String productId) => api.get<Object?>(
    '/products/$productId',
    queryParameters: {'read': DateTime.now().microsecondsSinceEpoch},
  );

  static Future<void> waitOrder(
    WidgetTester tester,
    Dio api,
    String orderId,
    bool Function(Map<String, dynamic> order) reached,
    String description,
  ) async {
    for (var attempt = 0; attempt < 100; attempt++) {
      await tester.pump(const Duration(milliseconds: 200));
      final order = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/orders/$orderId'));
      if (reached(order)) {
        expect(tester.takeException(), isNull);
        return;
      }
    }
    fail('Order $orderId was never $description');
  }

  static Future<void> waitCartQuantity(WidgetTester tester, Dio api, int expected) async {
    for (var attempt = 0; attempt < 100; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
      final cart = apiPayload<Map<String, dynamic>>(await api.get<Object?>('/cart'));
      final items = cart['items'] as List<dynamic>;
      if (items.length == 1 && (items.single as Map)['quantity'] == expected) {
        expect(tester.takeException(), isNull);
        return;
      }
    }
    fail('Cart did not persist quantity $expected');
  }

  /// Captures the screen, then audits it the way a screen reader sees it:
  /// every tappable control has a label and at least a 48 dp target.
  /// Android's TalkBack reads this same semantics tree, here at the run's
  /// language and text size.
  static Future<void> screenshot(
    WidgetTester tester,
    IntegrationTestWidgetsFlutterBinding binding,
    String name,
  ) async {
    await binding.takeScreenshot(name);
    final semantics = tester.ensureSemantics();
    try {
      for (final guideline in [labeledTapTargetGuideline, androidTapTargetGuideline]) {
        final result = await guideline.evaluate(tester);
        if (!result.passed) {
          screenReaderFindings.add('$name: ${result.reason ?? ''}');
          debugPrint('E2E screen reader finding on $name: ${result.reason ?? ''}');
        }
      }
    } finally {
      semantics.dispose();
    }
  }

  /// Screen-reader findings from every screenshot; the journey fails at its
  /// end when there are any, so one run lists them all.
  static final screenReaderFindings = <String>[];
}

/// Stands in for the system photo picker (native UI the test cannot tap) and
/// returns a real file from the device.
class DevicePhotoPicker extends ImagePickerPlatform {
  DevicePhotoPicker(this.path);

  final String path;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => XFile(path, name: 'android-journey-photo.png', mimeType: 'image/png');
}

/// Records the files the app hands to the share sheet.
class RecordingFileShare implements FileShareGateway {
  final files = <({String name, String mimeType, Uint8List bytes})>[];

  @override
  Future<ShareResult> shareFile({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
    required Rect origin,
    String? subject,
  }) async {
    files.add((name: fileName, mimeType: mimeType, bytes: bytes));
    return const ShareResult('', .success);
  }
}
