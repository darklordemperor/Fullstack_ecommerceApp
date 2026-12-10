// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'review_photo_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(reviewPhotoPicker)
final reviewPhotoPickerProvider = ReviewPhotoPickerProvider._();

final class ReviewPhotoPickerProvider
    extends
        $FunctionalProvider<
          ReviewPhotoPicker,
          ReviewPhotoPicker,
          ReviewPhotoPicker
        >
    with $Provider<ReviewPhotoPicker> {
  ReviewPhotoPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reviewPhotoPickerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reviewPhotoPickerHash();

  @$internal
  @override
  $ProviderElement<ReviewPhotoPicker> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReviewPhotoPicker create(Ref ref) {
    return reviewPhotoPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReviewPhotoPicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReviewPhotoPicker>(value),
    );
  }
}

String _$reviewPhotoPickerHash() => r'e8ea00908d674ecaaaa9835e65c64732e0361926';

/// Uploads review photos for one product while its review dialog is open.
/// Photos are stored at once; they reach the review only when it is saved.

@ProviderFor(ReviewPhotoDraft)
final reviewPhotoDraftProvider = ReviewPhotoDraftFamily._();

/// Uploads review photos for one product while its review dialog is open.
/// Photos are stored at once; they reach the review only when it is saved.
final class ReviewPhotoDraftProvider
    extends $NotifierProvider<ReviewPhotoDraft, ReviewPhotoDraftState> {
  /// Uploads review photos for one product while its review dialog is open.
  /// Photos are stored at once; they reach the review only when it is saved.
  ReviewPhotoDraftProvider._({
    required ReviewPhotoDraftFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'reviewPhotoDraftProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$reviewPhotoDraftHash();

  @override
  String toString() {
    return r'reviewPhotoDraftProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ReviewPhotoDraft create() => ReviewPhotoDraft();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReviewPhotoDraftState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReviewPhotoDraftState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ReviewPhotoDraftProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$reviewPhotoDraftHash() => r'f35193b75d6bc6ed836770d9dbc840c9370ec6f2';

/// Uploads review photos for one product while its review dialog is open.
/// Photos are stored at once; they reach the review only when it is saved.

final class ReviewPhotoDraftFamily extends $Family
    with
        $ClassFamilyOverride<
          ReviewPhotoDraft,
          ReviewPhotoDraftState,
          ReviewPhotoDraftState,
          ReviewPhotoDraftState,
          String
        > {
  ReviewPhotoDraftFamily._()
    : super(
        retry: null,
        name: r'reviewPhotoDraftProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Uploads review photos for one product while its review dialog is open.
  /// Photos are stored at once; they reach the review only when it is saved.

  ReviewPhotoDraftProvider call(String productId) =>
      ReviewPhotoDraftProvider._(argument: productId, from: this);

  @override
  String toString() => r'reviewPhotoDraftProvider';
}

/// Uploads review photos for one product while its review dialog is open.
/// Photos are stored at once; they reach the review only when it is saved.

abstract class _$ReviewPhotoDraft extends $Notifier<ReviewPhotoDraftState> {
  late final _$args = ref.$arg as String;
  String get productId => _$args;

  ReviewPhotoDraftState build(String productId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ReviewPhotoDraftState, ReviewPhotoDraftState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ReviewPhotoDraftState, ReviewPhotoDraftState>,
              ReviewPhotoDraftState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
