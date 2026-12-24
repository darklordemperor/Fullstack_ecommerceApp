import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/device/device_name.dart';
import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/signed_in_device.dart';
import 'package:ecommerce_frontend/features/auth/domain/repositories/signed_in_device_repository.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/signed_in_devices_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/screens/signed_in_devices_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/scroll_helpers.dart';
import 'helpers/settle.dart';

SignedInDevice _device(String id, String name, {bool current = false}) => SignedInDevice(
  id: id,
  name: name,
  signedInAt: DateTime(2026, 12, 1, 9, 30),
  lastUsedAt: DateTime(2026, 12, 24, 18),
  current: current,
);

class _FakeDevices implements SignedInDeviceRepository {
  List<SignedInDevice> list = [
    _device('phone', 'Google Pixel 10', current: true),
    _device('laptop', 'Chrome, Windows'),
    _device('old', ''),
  ];
  Exception? failure;

  @override
  Future<List<SignedInDevice>> devices() async => list;

  @override
  Future<void> signOut(String id) async {
    if (failure case final error?) throw error;
    list = [...list.where((device) => device.id != id)];
  }

  @override
  Future<void> signOutOthers() async => list = [...list.where((device) => device.current)];
}

void main() {
  Future<_FakeDevices> pump(
    WidgetTester tester, {
    String language = 'en',
    double textScale = 1,
  }) async {
    final devices = _FakeDevices();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [signedInDeviceRepositoryProvider.overrideWithValue(devices)],
        child: MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: .linear(textScale)),
            child: child!,
          ),
          home: const SignedInDevicesScreen(),
        ),
      ),
    );
    await tester.pumpUntilSettled();
    return devices;
  }

  testWidgets('one device, then all others are signed out', (tester) async {
    await pump(tester);
    expect(find.text('This device'), findsOneWidget);
    expect(find.text('Unknown device'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.deviceSignOut('phone')), findsNothing);

    await tapInList(tester, find.byKey(AppWidgetKeys.deviceSignOut('laptop')));
    expect(find.text('Sign out Chrome, Windows?'), findsOneWidget);
    await tester.tap(find.byKey(AppWidgetKeys.deviceSignOutConfirm));
    await tester.pumpUntilSettled();
    expect(find.text('Chrome, Windows'), findsNothing);
    expect(find.text('Unknown device'), findsOneWidget);

    await tapInList(tester, find.byKey(AppWidgetKeys.devicesSignOutOthers));
    await tester.tap(find.byKey(AppWidgetKeys.deviceSignOutConfirm));
    await tester.pumpUntilSettled();
    expect(find.text('Unknown device'), findsNothing);
    expect(find.text('Google Pixel 10'), findsOneWidget);
    expect(find.byKey(AppWidgetKeys.devicesSignOutOthers), findsNothing);
  });

  testWidgets('a failed sign-out keeps the device and says so', (tester) async {
    final devices = await pump(tester)
      ..failure = Exception('down');
    await tapInList(tester, find.byKey(AppWidgetKeys.deviceSignOut('laptop')));
    await tester.tap(find.byKey(AppWidgetKeys.deviceSignOutConfirm));
    await tester.pumpUntilSettled();
    expect(devices.list, hasLength(3));
    expect(find.text('Chrome, Windows'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('fits a small phone in Thai with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, language: 'th', textScale: 2);
    await tapInList(tester, find.byKey(AppWidgetKeys.devicesSignOutOthers));
    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  test('a phone is named by brand and model', () {
    expect(joinBrandAndModel('google', 'Pixel 10'), 'Google Pixel 10');
    expect(joinBrandAndModel('OnePlus', 'ONEPLUS A6013'), 'ONEPLUS A6013');
    expect(joinBrandAndModel('', 'X1'), 'X1');
  });

  test('only requests that start a session name the device', () async {
    final sent = <String, Object?>{};
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'))
      ..interceptors.add(DeviceNameInterceptor(() async => 'Pixel 10 ✓'))
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            sent[options.path] = options.headers[DeviceNameInterceptor.header];
            handler.resolve(Response(requestOptions: options));
          },
        ),
      );
    await dio.post<Object?>('/auth/login');
    await dio.post<Object?>('/auth/refresh');
    await dio.get<Object?>('/products');
    expect(sent, {'/auth/login': 'Pixel 10', '/auth/refresh': 'Pixel 10', '/products': null});
  });
}
