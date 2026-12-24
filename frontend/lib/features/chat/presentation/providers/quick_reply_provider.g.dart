// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quick_reply_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(quickReplyRepository)
final quickReplyRepositoryProvider = QuickReplyRepositoryProvider._();

final class QuickReplyRepositoryProvider
    extends
        $FunctionalProvider<
          QuickReplyRepository,
          QuickReplyRepository,
          QuickReplyRepository
        >
    with $Provider<QuickReplyRepository> {
  QuickReplyRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quickReplyRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quickReplyRepositoryHash();

  @$internal
  @override
  $ProviderElement<QuickReplyRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  QuickReplyRepository create(Ref ref) {
    return quickReplyRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(QuickReplyRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<QuickReplyRepository>(value),
    );
  }
}

String _$quickReplyRepositoryHash() =>
    r'72c6fac80c799b4f09d1f1da1cecfef199de917f';

/// The shop's saved answers, in its order.

@ProviderFor(QuickReplies)
final quickRepliesProvider = QuickRepliesProvider._();

/// The shop's saved answers, in its order.
final class QuickRepliesProvider
    extends $AsyncNotifierProvider<QuickReplies, List<String>> {
  /// The shop's saved answers, in its order.
  QuickRepliesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quickRepliesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quickRepliesHash();

  @$internal
  @override
  QuickReplies create() => QuickReplies();
}

String _$quickRepliesHash() => r'76a7702d17caf4c46785bdbf90a2b37d1d39a587';

/// The shop's saved answers, in its order.

abstract class _$QuickReplies extends $AsyncNotifier<List<String>> {
  FutureOr<List<String>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<String>>, List<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<String>>, List<String>>,
              AsyncValue<List<String>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
