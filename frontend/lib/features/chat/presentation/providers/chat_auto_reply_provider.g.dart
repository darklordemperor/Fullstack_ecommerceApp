// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_auto_reply_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(chatAutoReplyRepository)
final chatAutoReplyRepositoryProvider = ChatAutoReplyRepositoryProvider._();

final class ChatAutoReplyRepositoryProvider
    extends
        $FunctionalProvider<
          ChatAutoReplyRepository,
          ChatAutoReplyRepository,
          ChatAutoReplyRepository
        >
    with $Provider<ChatAutoReplyRepository> {
  ChatAutoReplyRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatAutoReplyRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatAutoReplyRepositoryHash();

  @$internal
  @override
  $ProviderElement<ChatAutoReplyRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ChatAutoReplyRepository create(Ref ref) {
    return chatAutoReplyRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChatAutoReplyRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChatAutoReplyRepository>(value),
    );
  }
}

String _$chatAutoReplyRepositoryHash() =>
    r'572772fb1ec5c17d602182b6e9a1b74bffdb0c08';

/// What the shop answers while it is away.

@ProviderFor(ChatAutoReply)
final chatAutoReplyProvider = ChatAutoReplyProvider._();

/// What the shop answers while it is away.
final class ChatAutoReplyProvider
    extends $AsyncNotifierProvider<ChatAutoReply, ChatAutoReplyModel> {
  /// What the shop answers while it is away.
  ChatAutoReplyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatAutoReplyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatAutoReplyHash();

  @$internal
  @override
  ChatAutoReply create() => ChatAutoReply();
}

String _$chatAutoReplyHash() => r'57778ed556bd0210db48e917fdc082ecfbe317a0';

/// What the shop answers while it is away.

abstract class _$ChatAutoReply extends $AsyncNotifier<ChatAutoReplyModel> {
  FutureOr<ChatAutoReplyModel> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<ChatAutoReplyModel>, ChatAutoReplyModel>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ChatAutoReplyModel>, ChatAutoReplyModel>,
              AsyncValue<ChatAutoReplyModel>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
