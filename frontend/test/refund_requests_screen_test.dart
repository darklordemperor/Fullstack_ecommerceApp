import 'package:ecommerce_frontend/features/growth/domain/entities/growth_models.dart';
import 'package:ecommerce_frontend/features/growth/presentation/providers/growth_provider.dart';
import 'package:ecommerce_frontend/features/growth/presentation/screens/refund_requests_screen.dart';
import 'package:ecommerce_frontend/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/paged_fakes.dart';

void main() {
  testWidgets('shows customer-safe provider refund states', (tester) async {
    final processing = RefundRequestModel.fromJson({
      'id': 'refund-processing',
      'order_id': 'order-processing',
      'reason': 'The delivered item was damaged.',
      'status': 'approved_pending_provider',
      'risk_score': 10,
      'risk_signals': <String>[],
      'amount_satang': 19900,
      'currency': 'thb',
      'payment_provider': 'stripe',
      'payment_reference': 'pi_paid_42',
      'provider_refund_id': 're_pending_42',
      'provider_status': 'pending',
      'next_reconcile_at': '2026-11-07T10:00:00Z',
      'created_at': '2026-11-07T09:00:00Z',
      'updated_at': '2026-11-07T09:30:00Z',
    });
    final failed = RefundRequestModel.fromJson({
      'id': 'refund-failed',
      'order_id': 'order-failed',
      'reason': 'The delivered item was incorrect.',
      'status': 'provider_failed',
      'risk_score': 15,
      'risk_signals': <String>[],
      'amount_satang': 25000,
      'currency': 'thb',
      'payment_provider': 'stripe',
      'payment_reference': 'pi_paid_43',
      'provider_refund_id': 're_failed_43',
      'provider_status': 'failed',
      'provider_failure_reason': 'provider_internal_code',
      'created_at': '2026-11-07T09:00:00Z',
      'updated_at': '2026-11-07T09:30:00Z',
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          refundRequestsProvider.overrideWith(() => FixedRefundRequests([processing, failed])),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RefundRequestsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Refund processing'), findsOneWidget);
    expect(find.text('Refund needs attention'), findsOneWidget);
    expect(find.textContaining('refreshes automatically'), findsOneWidget);
    expect(find.textContaining('without charging you again'), findsOneWidget);
    expect(find.textContaining('provider_internal_code'), findsNothing);
  });
}
