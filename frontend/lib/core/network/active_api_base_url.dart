import 'package:ecommerce_frontend/core/constants/api_constants.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'active_api_base_url.g.dart';

/// The API base URL requests currently reach. Development builds fail over
/// between candidate hosts; media paths resolve against the one that worked.
@Riverpod(keepAlive: true)
class ActiveApiBaseUrl extends _$ActiveApiBaseUrl {
  @override
  String build() => ApiConstants.baseUrl;

  void set(String value) {
    if (value != state) state = value;
  }
}
