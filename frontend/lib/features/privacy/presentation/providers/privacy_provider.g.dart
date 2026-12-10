// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'privacy_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(privacyRepository)
final privacyRepositoryProvider = PrivacyRepositoryProvider._();

final class PrivacyRepositoryProvider
    extends
        $FunctionalProvider<
          PrivacyRepository,
          PrivacyRepository,
          PrivacyRepository
        >
    with $Provider<PrivacyRepository> {
  PrivacyRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'privacyRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$privacyRepositoryHash();

  @$internal
  @override
  $ProviderElement<PrivacyRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PrivacyRepository create(Ref ref) {
    return privacyRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PrivacyRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PrivacyRepository>(value),
    );
  }
}

String _$privacyRepositoryHash() => r'b9355345e812c155e25a7efeb3a0a03b1bfdb19e';

/// The signed-in user's consents. Changes replace the state with what the
/// server stored; errors are rethrown for the screen to show.

@ProviderFor(ConsentSettings)
final consentSettingsProvider = ConsentSettingsProvider._();

/// The signed-in user's consents. Changes replace the state with what the
/// server stored; errors are rethrown for the screen to show.
final class ConsentSettingsProvider
    extends $AsyncNotifierProvider<ConsentSettings, ConsentState> {
  /// The signed-in user's consents. Changes replace the state with what the
  /// server stored; errors are rethrown for the screen to show.
  ConsentSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'consentSettingsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$consentSettingsHash();

  @$internal
  @override
  ConsentSettings create() => ConsentSettings();
}

String _$consentSettingsHash() => r'ba02591f48fac9c944398c6132a9aacc27f86721';

/// The signed-in user's consents. Changes replace the state with what the
/// server stored; errors are rethrown for the screen to show.

abstract class _$ConsentSettings extends $AsyncNotifier<ConsentState> {
  FutureOr<ConsentState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ConsentState>, ConsentState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ConsentState>, ConsentState>,
              AsyncValue<ConsentState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Downloads the personal-data export and hands it to the share sheet as a
/// JSON file. The state is loading while it runs and holds the last error.

@ProviderFor(PersonalDataExporter)
final personalDataExporterProvider = PersonalDataExporterProvider._();

/// Downloads the personal-data export and hands it to the share sheet as a
/// JSON file. The state is loading while it runs and holds the last error.
final class PersonalDataExporterProvider
    extends $AsyncNotifierProvider<PersonalDataExporter, void> {
  /// Downloads the personal-data export and hands it to the share sheet as a
  /// JSON file. The state is loading while it runs and holds the last error.
  PersonalDataExporterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'personalDataExporterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$personalDataExporterHash();

  @$internal
  @override
  PersonalDataExporter create() => PersonalDataExporter();
}

String _$personalDataExporterHash() =>
    r'4ab64ab41c8db4d04b227dc1d146ae657e0c5fa3';

/// Downloads the personal-data export and hands it to the share sheet as a
/// JSON file. The state is loading while it runs and holds the last error.

abstract class _$PersonalDataExporter extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
