import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/profile/presentation/screens/profile_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// Steps shared by the journeys that drive the app against the real API.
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
    for (int frame = 0; frame < 30; frame++) {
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
    for (int attempt = 0; attempt < 400; attempt++) {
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

  /// Signs in on the login page as a fixture account.
  static Future<void> signInToApp(WidgetTester tester, String email) async {
    await waitFor(tester, find.byKey(AppWidgetKeys.loginSubmitButton));
    await tester.enterText(find.byKey(AppWidgetKeys.loginEmailField), email);
    await tester.enterText(find.byKey(AppWidgetKeys.loginPasswordField), 'abc12345');
    // An open keyboard can cover the button.
    await dismissKeyboard(tester);
    final submit = find.byKey(AppWidgetKeys.loginSubmitButton);
    await tester.ensureVisible(submit);
    await settle(tester);
    await tester.tap(submit);
    await waitFor(tester, find.byKey(AppWidgetKeys.homeScreen));
  }

  /// Goes back with the page's button labelled [tooltip], to [expected].
  static Future<void> back(WidgetTester tester, String tooltip, Finder expected) async {
    await tester.tap(find.byTooltip(tooltip).last);
    await waitFor(tester, expected);
  }

  /// A page's list of rows, whichever of the two widgets draws it
  /// (an AppSectionedList is a CustomScrollView).
  static final _pageList = find.byWidgetPredicate(
    (widget) => widget is ListView || widget is CustomScrollView,
  );

  /// Scrolls the open dashboard tab, or the cart, to [finder].
  static Future<void> revealInList(WidgetTester tester, Finder finder) async {
    await waitFor(tester, _pageList);
    await tester.scrollUntilVisible(
      finder,
      160,
      scrollable: find.descendant(of: _pageList.first, matching: find.byType(Scrollable)).first,
    );
    await tester.ensureVisible(finder);
    await settle(tester);
  }

  /// Scrolls the page back up to [finder]: the page's list takes sections
  /// that are far away off the screen.
  static Future<void> revealAbove(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      -160,
      scrollable: find.descendant(of: _pageList.first, matching: find.byType(Scrollable)).first,
    );
    await reveal(tester, finder);
  }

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

  /// Reveals [finder] in the middle of the page and taps it once it has stayed
  /// in place for half a second. [settle] returns while a request is still
  /// running, and what it loads moves the page: a target at the very top then
  /// slips under the app bar and the tap misses it. A message that covers the
  /// target is waited for too.
  static Future<void> revealAndTap(WidgetTester tester, Finder finder) async {
    await reveal(tester, finder);
    final target = finder.hitTestable();
    Offset? last;
    int still = 0;
    for (int attempt = 0; attempt < 400; attempt++) {
      if (still == 0) await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      final now = target.evaluate().isEmpty ? null : tester.getCenter(target);
      still = now != null && now == last ? still + 1 : 0;
      last = now;
      if (still == 5) return tester.tap(target);
    }
    fail('Timed out waiting for a still target to tap');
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
    String description, {
    int attempts = 100,
  }) async {
    for (int attempt = 0; attempt < attempts; attempt++) {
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

  /// Asks the runner (scripts/test-real-backend-android.sh, which reads the
  /// log) to switch the device's airplane mode, then waits until a request of
  /// the test's own shows that the network is really gone, or back.
  static Future<void> connection({required bool on}) async {
    debugPrint('E2E: connection ${on ? 'on' : 'off'}, please');
    final client = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
      ),
    );
    try {
      for (int attempt = 0; attempt < 120; attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (await _reaches(client) == on) return;
      }
    } finally {
      client.close(force: true);
    }
    fail('The runner never switched the connection ${on ? 'on' : 'off'}');
  }

  static Future<bool> _reaches(Dio client) async {
    try {
      await client.get<Object?>('/categories');
      return true;
    } on DioException {
      return false;
    }
  }

  /// The newest 6-digit code mailed to [to] under [subject], read from the
  /// fixture's capture mailbox (Mailpit) at E2E_MAILBOX_URL. The backend
  /// delivered it over real SMTP.
  static Future<String> mailedCode(WidgetTester tester, String to, String subject) async {
    const mailbox = String.fromEnvironment('E2E_MAILBOX_URL');
    expect(mailbox, isNotEmpty, reason: 'pass E2E_MAILBOX_URL, the fixture mailbox');
    final client = Dio(httpOptions(mailbox));
    try {
      for (int attempt = 0; attempt < 75; attempt++) {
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

  /// Waits until a mail with [subject] in its subject has reached [to].
  static Future<void> waitForMail(WidgetTester tester, String to, String subject) async {
    const mailbox = String.fromEnvironment('E2E_MAILBOX_URL');
    final client = Dio(httpOptions(mailbox));
    try {
      await waitApi(tester, () async {
        final search = await client.get<Map<String, dynamic>>(
          '/api/v1/search',
          queryParameters: {'query': 'to:"$to" subject:"$subject"'},
        );
        return (search.data?['messages'] as List<dynamic>? ?? const []).isNotEmpty;
      }, 'mail "$subject" to $to');
    } finally {
      client.close();
    }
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
    // Android can lose a request to hide that comes while the keyboard is
    // still on its way up, and then leaves it open: ask again.
    for (int tick = 1; tick <= 100 && tester.view.viewInsets.bottom > 0; tick++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (tick % 20 == 0) await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    }
    await waitUntil(tester, () => tester.view.viewInsets.bottom == 0, 'the keyboard to close');
  }

  static Future<void> waitForKeyboard(WidgetTester tester, Finder field, String description) async {
    const requests = 3;
    for (int request = 1; request <= requests; request++) {
      for (int tick = 0; tick < 150; tick++) {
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
    for (int attempt = 0; attempt < 100; attempt++) {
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
    for (int attempt = 0; attempt < 100; attempt++) {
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
