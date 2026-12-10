// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'seller_profile_editor_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(SellerProfileEditor)
final sellerProfileEditorProvider = SellerProfileEditorProvider._();

final class SellerProfileEditorProvider
    extends $AsyncNotifierProvider<SellerProfileEditor, SellerProfileModel> {
  SellerProfileEditorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sellerProfileEditorProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sellerProfileEditorHash();

  @$internal
  @override
  SellerProfileEditor create() => SellerProfileEditor();
}

String _$sellerProfileEditorHash() =>
    r'eac20c3ad9eb18c063133cb613901fa9c8d85579';

abstract class _$SellerProfileEditor
    extends $AsyncNotifier<SellerProfileModel> {
  FutureOr<SellerProfileModel> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<SellerProfileModel>, SellerProfileModel>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SellerProfileModel>, SellerProfileModel>,
              AsyncValue<SellerProfileModel>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
