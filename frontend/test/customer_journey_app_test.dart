import 'package:flutter_test/flutter_test.dart';

import '../integration_test/customer_journey_test.dart' as customer_journey;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  customer_journey.registerCustomerJourneyTests();
}
