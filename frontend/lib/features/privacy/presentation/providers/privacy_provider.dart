import 'dart:convert';
import 'dart:ui';

import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/core/share/file_share.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/privacy/data/repositories/privacy_repository_impl.dart';
import 'package:ecommerce_frontend/features/privacy/domain/entities/consent_state.dart';
import 'package:ecommerce_frontend/features/privacy/domain/repositories/privacy_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'privacy_provider.g.dart';

@riverpod
PrivacyRepository privacyRepository(Ref ref) {
  return PrivacyRepositoryImpl(ref.watch(dioProvider));
}

/// The signed-in user's consents. Changes replace the state with what the
/// server stored; errors are rethrown for the screen to show.
@riverpod
class ConsentSettings extends _$ConsentSettings {
  @override
  Future<ConsentState> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(privacyRepositoryProvider).consents();
  }

  Future<void> setMarketing({required bool enabled}) async {
    final repository = ref.read(privacyRepositoryProvider);
    final updated = await repository.updateConsents(marketing: enabled);
    if (ref.mounted) state = AsyncData(updated);
  }

  /// Accepts the policy text this app shows, then reloads the user so the
  /// profile stops asking for acceptance.
  Future<void> acceptPolicy() async {
    final repository = ref.read(privacyRepositoryProvider);
    final updated = await repository.updateConsents(acceptPolicyVersion: privacyPolicyVersion);
    if (!ref.mounted) return;
    state = AsyncData(updated);
    await ref.read(authProvider.notifier).refreshMe();
  }
}

/// Downloads the personal-data export and hands it to the share sheet as a
/// JSON file. The state is loading while it runs and holds the last error.
@riverpod
class PersonalDataExporter extends _$PersonalDataExporter {
  @override
  Future<void> build() async {}

  Future<void> exportAndShare(Rect origin, {DateTime? now}) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final json = await ref.read(privacyRepositoryProvider).exportData();
      if (!ref.mounted) return;
      await ref
          .read(fileShareGatewayProvider)
          .shareFile(
            fileName: personalDataFileName(now ?? .now()),
            mimeType: 'application/json',
            bytes: utf8.encode(json),
            origin: origin,
          );
    });
    if (!ref.mounted) return;
    state = result;
  }
}

/// `personal-data-YYYY-MM-DD.json`, matching the API's attachment name.
String personalDataFileName(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'personal-data-${date.year}-${two(date.month)}-${two(date.day)}.json';
}
