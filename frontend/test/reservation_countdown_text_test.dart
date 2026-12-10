import 'package:ecommerce_frontend/features/order/presentation/widgets/reservation_countdown_text.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows an active reservation countdown', (tester) async {
    await tester.pumpWidget(
      LocalizedCountdownTestApp(
        child: ReservationCountdownText(
          expiresAt: DateTime.timestamp().add(const Duration(minutes: 2)),
        ),
      ),
    );

    expect(find.textContaining('Time remaining:'), findsOneWidget);
    expect(find.textContaining('01:'), findsOneWidget);
  });

  testWidgets('shows reconciliation copy after expiration', (tester) async {
    await tester.pumpWidget(
      LocalizedCountdownTestApp(
        child: ReservationCountdownText(
          expiresAt: DateTime.timestamp().subtract(const Duration(seconds: 1)),
        ),
      ),
    );

    expect(find.textContaining('Reservation expired'), findsOneWidget);
  });
}

class LocalizedCountdownTestApp extends StatelessWidget {
  const LocalizedCountdownTestApp({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );
  }
}
