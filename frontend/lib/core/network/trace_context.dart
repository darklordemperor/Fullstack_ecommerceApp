import 'dart:math';

abstract final class TraceHeaders {
  static const requestId = 'X-Request-ID';
  static const traceParent = 'traceparent';
  static const traceId = 'X-Trace-ID';
}

final class ClientTraceContext {
  const ClientTraceContext({
    required this.requestId,
    required this.traceId,
    required this.spanId,
  });

  final String requestId;
  final String traceId;
  final String spanId;

  String get traceParent => '00-$traceId-$spanId-01';
}

abstract final class TraceContext {
  static final _traceParentPattern = RegExp(
    r'^00-([0-9a-f]{32})-([0-9a-f]{16})-(0[01])$',
  );
  static final _requestIdPattern = RegExp(
    r'^[A-Za-z0-9][A-Za-z0-9._:-]{0,127}$',
  );

  static ClientTraceContext create([Random? random]) {
    final source = random ?? Random.secure();
    final traceId = _nonZeroHex(source, 16);
    return ClientTraceContext(
      requestId: traceId,
      traceId: traceId,
      spanId: _nonZeroHex(source, 8),
    );
  }

  static bool isValidTraceParent(Object? value) =>
      value is String && _traceParentPattern.hasMatch(value);

  static bool isValidRequestId(Object? value) =>
      value is String && _requestIdPattern.hasMatch(value);

  static String? traceIdFromTraceParent(Object? value) {
    if (value is! String) return null;
    final match = _traceParentPattern.firstMatch(value);
    return match?.group(1);
  }

  static String _nonZeroHex(Random random, int byteCount) {
    while (true) {
      final buffer = StringBuffer();
      var hasNonZeroByte = false;
      for (var i = 0; i < byteCount; i++) {
        final byte = random.nextInt(256);
        hasNonZeroByte = hasNonZeroByte || byte != 0;
        buffer.write(byte.toRadixString(16).padLeft(2, '0'));
      }
      if (hasNonZeroByte) return buffer.toString();
    }
  }
}
