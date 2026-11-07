import 'dart:math';

import 'package:dio/dio.dart';
import 'package:ecommerce_frontend/core/network/api_error_reference.dart';
import 'package:ecommerce_frontend/core/network/trace_context.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('client trace context follows the W3C traceparent contract', () {
    final trace = TraceContext.create(Random(42));

    expect(trace.requestId, trace.traceId);
    expect(trace.traceId, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(trace.spanId, matches(RegExp(r'^[0-9a-f]{16}$')));
    expect(TraceContext.isValidTraceParent(trace.traceParent), isTrue);
    expect(
      TraceContext.traceIdFromTraceParent(trace.traceParent),
      trace.traceId,
    );
  });

  test('API error reference prefers the server trace id', () {
    final options = RequestOptions(
      path: '/products',
      headers: {TraceHeaders.requestId: 'client-request-id'},
    );
    final response = Response<dynamic>(
      requestOptions: options,
      statusCode: 500,
      data: {
        'error': 'internal server error',
        'request_id': 'server-request-id',
        'trace_id': '0af7651916cd43dd8448eb211c80319c',
      },
    );
    final error = DioException.badResponse(
      statusCode: 500,
      requestOptions: options,
      response: response,
    );

    expect(
      apiErrorReference(error),
      '0af7651916cd43dd8448eb211c80319c',
    );
  });

  test('connection failures retain the client request reference', () {
    final options = RequestOptions(
      path: '/products',
      headers: {TraceHeaders.requestId: 'client-request-id'},
    );
    final error = DioException.connectionError(
      requestOptions: options,
      reason: 'offline',
    );

    expect(
      withApiErrorReference('Cannot connect.', error),
      'Cannot connect. Reference: client-request-id',
    );
  });
}
