// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'text_file_picker.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(textFilePicker)
final textFilePickerProvider = TextFilePickerProvider._();

final class TextFilePickerProvider
    extends $FunctionalProvider<TextFilePicker, TextFilePicker, TextFilePicker>
    with $Provider<TextFilePicker> {
  TextFilePickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'textFilePickerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$textFilePickerHash();

  @$internal
  @override
  $ProviderElement<TextFilePicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TextFilePicker create(Ref ref) {
    return textFilePicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TextFilePicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TextFilePicker>(value),
    );
  }
}

String _$textFilePickerHash() => r'9ac680bb3acbfff89030dd40864228b732d03637';
