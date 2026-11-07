import 'package:dio/dio.dart';

import 'package:ecommerce_frontend/core/network/trace_context.dart';

String? apiErrorReference(Object error) {
  if (error is! DioException) return null;
  final data = error.response?.data;
  if (data is Map) {
    final traceId = data['trace_id'];
    if (traceId is String && traceId.isNotEmpty) return traceId;
    final requestId = data['request_id'];
    if (requestId is String && requestId.isNotEmpty) return requestId;
  }
  final responseTraceId = error.response?.headers.value(TraceHeaders.traceId);
  if (responseTraceId != null && responseTraceId.isNotEmpty) {
    return responseTraceId;
  }
  final responseRequestId = error.response?.headers.value(TraceHeaders.requestId);
  if (responseRequestId != null && responseRequestId.isNotEmpty) {
    return responseRequestId;
  }
  final requestId = error.requestOptions.headers[TraceHeaders.requestId];
  return requestId is String && requestId.isNotEmpty ? requestId : null;
}

String withApiErrorReference(String message, Object error) {
  final reference = apiErrorReference(error);
  return reference == null ? message : '$message Reference: $reference';
}
