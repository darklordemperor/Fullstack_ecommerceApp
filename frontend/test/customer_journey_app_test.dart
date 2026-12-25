import 'package:flutter_test/flutter_test.dart';

import 'helpers/customer_journey.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'customer signs in, adds a product, checks out, and views the order',
    runCustomerJourney,
    tags: 'integration',
  );
}
