import 'package:dio/io.dart';
import 'package:ecommerce_frontend/core/network/kept_connections_io.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a connection outlives the reading of a page, not the server\'s limit', () {
    final client = (keptConnections() as IOHttpClientAdapter).createHttpClient!();
    addTearDown(client.close);
    expect(client.idleTimeout, greaterThanOrEqualTo(const Duration(seconds: 15)));
    expect(client.idleTimeout, lessThan(const Duration(seconds: 60)));
  });
}
