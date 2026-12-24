import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/auth/data/repositories/signed_in_device_repository_impl.dart';
import 'package:ecommerce_frontend/features/auth/domain/entities/signed_in_device.dart';
import 'package:ecommerce_frontend/features/auth/domain/repositories/signed_in_device_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'signed_in_devices_provider.g.dart';

@riverpod
SignedInDeviceRepository signedInDeviceRepository(Ref ref) =>
    SignedInDeviceRepositoryImpl(ref.watch(dioProvider));

/// Where the account is signed in, this device first.
@riverpod
class SignedInDevices extends _$SignedInDevices {
  @override
  Future<List<SignedInDevice>> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(signedInDeviceRepositoryProvider).devices();
  }

  Future<Object?> signOut(String id) => _change((repository) => repository.signOut(id));

  Future<Object?> signOutOthers() => _change((repository) => repository.signOutOthers());

  /// Returns why it failed; null when it worked. Either way the list is read
  /// again: a device may have signed out by itself meanwhile.
  Future<Object?> _change(Future<void> Function(SignedInDeviceRepository repository) change) async {
    final repository = ref.read(signedInDeviceRepositoryProvider);
    Object? failure;
    try {
      await change(repository);
    } catch (error) {
      failure = error;
    }
    if (ref.mounted) ref.invalidateSelf();
    return failure;
  }
}
