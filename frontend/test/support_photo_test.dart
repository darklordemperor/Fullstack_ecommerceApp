import 'dart:convert';
import 'dart:typed_data';

import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:ecommerce_frontend/core/settings/app_settings.dart';
import 'package:ecommerce_frontend/core/testing/app_widget_keys.dart';
import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/domain/repositories/growth_repository.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/support_screen.dart';
import 'package:ecommerce_frontend/features/product/presentation/providers/review_photo_provider.dart';
import 'package:ecommerce_frontend/features/product/presentation/widgets/review_photo_widgets.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/responsive_fixtures.dart';
import 'helpers/settle.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

class _Picker implements ReviewPhotoPicker {
  const _Picker();

  @override
  Future<PickedReviewPhoto?> pick(BuildContext context) async => (bytes: _png, name: 'broken.png');
}

class _Support extends Fake implements GrowthRepository {
  final sent = <(String, String, int)>[];
  String status = 'open';

  @override
  Future<PagedList<SupportTicketModel>> supportTickets({int page = 1}) async => PagedList([
    .fromJson({
      'id': 'ticket-1',
      'subject': 'Broken lamp',
      'category': 'order',
      'status': status,
      'messages': [
        {'id': 'm1', 'author_role': 'customer', 'body': 'It is broken.'},
        for (int n = 0; n < sent.length; n++)
          {
            'id': 'photo-$n',
            'author_role': 'customer',
            'body': '',
            'photo': {'url': 's.jpg', 'thumbnail_url': 's-thumb.jpg'},
          },
      ],
    }),
  ]);

  @override
  Future<void> sendSupportPhoto(String id, Uint8List bytes, String fileName) async =>
      sent.add((id, fileName, bytes.length));
}

Future<void> _open(WidgetTester tester, _Support support) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingsProvider.overrideWith(() => SettingsStub('th')),
        growthRepositoryProvider.overrideWithValue(support),
        reviewPhotoPickerProvider.overrideWithValue(const _Picker()),
      ],
      child: MaterialApp(
        locale: const Locale('th'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const .linear(2)),
          child: child!,
        ),
        home: const SupportScreen(),
      ),
    ),
  );
  await tester.pumpUntilSettled();
  await tester.tap(find.text('Broken lamp'));
  await tester.pumpUntilSettled();
}

void main() {
  testWidgets('a customer looks at a photo and sends it to support', (tester) async {
    final support = _Support();
    await _open(tester, support);
    expect(find.byType(ReviewPhotoStrip), findsNothing);

    await tester.tap(find.byKey(AppWidgetKeys.supportSendPhotoButton));
    await tester.pumpUntilSettled();
    expect(support.sent, isEmpty, reason: 'the photo is shown before it is sent');
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpUntilSettled();

    expect(support.sent, [('ticket-1', 'broken.png', _png.length)]);
    expect(find.byType(ReviewPhotoStrip), findsOneWidget);
  });

  testWidgets('a closed request takes no photo', (tester) async {
    await _open(tester, _Support()..status = 'closed');
    final button = tester.widget<OutlinedButton>(find.byKey(AppWidgetKeys.supportSendPhotoButton));
    expect(button.enabled, isFalse);
  });
}
