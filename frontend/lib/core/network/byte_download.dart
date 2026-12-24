import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Downloads a file the API renders, such as a PDF.
Future<Uint8List> downloadBytes(Dio dio, String path, {Map<String, Object>? query}) async {
  try {
    final response = await dio.get<List<int>>(
      path,
      queryParameters: query,
      options: Options(responseType: .bytes),
    );
    return .fromList(response.data ?? const []);
  } on DioException catch (error) {
    // A refusal arrives as bytes too; decode the JSON error envelope so its
    // code reaches the shared error messages.
    if (error.response case final response? when response.data is List<int>) {
      response.data = _jsonOrBytes(response.data as List<int>);
    }
    rethrow;
  }
}

/// The JSON a byte response carries, or the bytes themselves when it is not JSON.
Object? _jsonOrBytes(List<int> bytes) {
  try {
    return jsonDecode(utf8.decode(bytes));
  } on FormatException {
    return bytes;
  }
}
