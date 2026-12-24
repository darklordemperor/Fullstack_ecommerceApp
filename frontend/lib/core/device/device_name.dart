import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'device_name.g.dart';

/// The phone's model, such as "Google Pixel 10", sent with a sign-in so that
/// the user recognizes it in their list of devices. Never a name the owner
/// gave it. Null where it is unknown; the API reads a browser by itself.
@Riverpod(keepAlive: true)
Future<String?> deviceName(Ref ref) async {
  if (kIsWeb) return null;
  try {
    return switch (defaultTargetPlatform) {
      .android => androidDeviceName(await DeviceInfoPlugin().androidInfo),
      .iOS => (await DeviceInfoPlugin().iosInfo).modelName,
      _ => null,
    };
  } on Exception {
    // A sign-in must not fail for want of a name.
    return null;
  }
}

/// The brand and model, without repeating a brand the model starts with.
@visibleForTesting
String androidDeviceName(AndroidDeviceInfo info) => joinBrandAndModel(info.brand, info.model);

@visibleForTesting
String joinBrandAndModel(String brand, String model) {
  if (brand.isEmpty || model.toLowerCase().startsWith(brand.toLowerCase())) return model;
  return '${brand[0].toUpperCase()}${brand.substring(1)} $model';
}
