// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'last_answers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(lastAnswers)
final lastAnswersProvider = LastAnswersProvider._();

final class LastAnswersProvider
    extends $FunctionalProvider<LastAnswers, LastAnswers, LastAnswers>
    with $Provider<LastAnswers> {
  LastAnswersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastAnswersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastAnswersHash();

  @$internal
  @override
  $ProviderElement<LastAnswers> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LastAnswers create(Ref ref) {
    return lastAnswers(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LastAnswers value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LastAnswers>(value),
    );
  }
}

String _$lastAnswersHash() => r'23364a4eb050a5c17c847f4a2aac832f9df09458';
