import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/customer_journey.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'customer signs in, adds a product, checks out, and views the order',
    runCustomerJourney,
    tags: 'integration',
  );
}
