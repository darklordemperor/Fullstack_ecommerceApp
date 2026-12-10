// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'content_report_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(contentReportRepository)
final contentReportRepositoryProvider = ContentReportRepositoryProvider._();

final class ContentReportRepositoryProvider
    extends
        $FunctionalProvider<
          ContentReportRepository,
          ContentReportRepository,
          ContentReportRepository
        >
    with $Provider<ContentReportRepository> {
  ContentReportRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contentReportRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contentReportRepositoryHash();

  @$internal
  @override
  $ProviderElement<ContentReportRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ContentReportRepository create(Ref ref) {
    return contentReportRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContentReportRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ContentReportRepository>(value),
    );
  }
}

String _$contentReportRepositoryHash() =>
    r'4d01dd8d72633dc0285dadd94759adeb41134cf4';

/// Sends reports of reviews and questions, one at a time.

@ProviderFor(ContentReportMutation)
final contentReportMutationProvider = ContentReportMutationProvider._();

/// Sends reports of reviews and questions, one at a time.
final class ContentReportMutationProvider
    extends $NotifierProvider<ContentReportMutation, ContentReportState> {
  /// Sends reports of reviews and questions, one at a time.
  ContentReportMutationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contentReportMutationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contentReportMutationHash();

  @$internal
  @override
  ContentReportMutation create() => ContentReportMutation();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContentReportState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ContentReportState>(value),
    );
  }
}

String _$contentReportMutationHash() =>
    r'880ba2e9d5575c4fb59af542509c87eb08ce060e';

/// Sends reports of reviews and questions, one at a time.

abstract class _$ContentReportMutation extends $Notifier<ContentReportState> {
  ContentReportState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ContentReportState, ContentReportState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ContentReportState, ContentReportState>,
              ContentReportState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
