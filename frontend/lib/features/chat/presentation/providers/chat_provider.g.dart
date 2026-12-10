// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(chatRepository)
final chatRepositoryProvider = ChatRepositoryProvider._();

final class ChatRepositoryProvider
    extends $FunctionalProvider<ChatRepository, ChatRepository, ChatRepository>
    with $Provider<ChatRepository> {
  ChatRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatRepositoryHash();

  @$internal
  @override
  $ProviderElement<ChatRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ChatRepository create(Ref ref) {
    return chatRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChatRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChatRepository>(value),
    );
  }
}

String _$chatRepositoryHash() => r'ef18f5b8d155df498b555d828364175cceefd015';

/// The user's conversations as a customer or as a shop, a page at a time.

@ProviderFor(Conversations)
final conversationsProvider = ConversationsFamily._();

/// The user's conversations as a customer or as a shop, a page at a time.
final class ConversationsProvider
    extends
        $AsyncNotifierProvider<Conversations, PagedList<ConversationModel>> {
  /// The user's conversations as a customer or as a shop, a page at a time.
  ConversationsProvider._({
    required ConversationsFamily super.from,
    required ChatSide super.argument,
  }) : super(
         retry: null,
         name: r'conversationsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$conversationsHash();

  @override
  String toString() {
    return r'conversationsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  Conversations create() => Conversations();

  @override
  bool operator ==(Object other) {
    return other is ConversationsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$conversationsHash() => r'e17dfd1bf448458f2f8fb0a6314a8c462a5086c9';

/// The user's conversations as a customer or as a shop, a page at a time.

final class ConversationsFamily extends $Family
    with
        $ClassFamilyOverride<
          Conversations,
          AsyncValue<PagedList<ConversationModel>>,
          PagedList<ConversationModel>,
          FutureOr<PagedList<ConversationModel>>,
          ChatSide
        > {
  ConversationsFamily._()
    : super(
        retry: null,
        name: r'conversationsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The user's conversations as a customer or as a shop, a page at a time.

  ConversationsProvider call(ChatSide side) =>
      ConversationsProvider._(argument: side, from: this);

  @override
  String toString() => r'conversationsProvider';
}

/// The user's conversations as a customer or as a shop, a page at a time.

abstract class _$Conversations
    extends $AsyncNotifier<PagedList<ConversationModel>> {
  late final _$args = ref.$arg as ChatSide;
  ChatSide get side => _$args;

  FutureOr<PagedList<ConversationModel>> build(ChatSide side);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<ConversationModel>>,
              PagedList<ConversationModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<ConversationModel>>,
                PagedList<ConversationModel>
              >,
              AsyncValue<PagedList<ConversationModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(ChatThread)
final chatThreadProvider = ChatThreadFamily._();

final class ChatThreadProvider
    extends $AsyncNotifierProvider<ChatThread, ChatThreadState> {
  ChatThreadProvider._({
    required ChatThreadFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'chatThreadProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$chatThreadHash();

  @override
  String toString() {
    return r'chatThreadProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ChatThread create() => ChatThread();

  @override
  bool operator ==(Object other) {
    return other is ChatThreadProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$chatThreadHash() => r'c364f501b28d3eb02d4915cd9607384001521b2a';

final class ChatThreadFamily extends $Family
    with
        $ClassFamilyOverride<
          ChatThread,
          AsyncValue<ChatThreadState>,
          ChatThreadState,
          FutureOr<ChatThreadState>,
          String
        > {
  ChatThreadFamily._()
    : super(
        retry: null,
        name: r'chatThreadProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ChatThreadProvider call(String conversationId) =>
      ChatThreadProvider._(argument: conversationId, from: this);

  @override
  String toString() => r'chatThreadProvider';
}

abstract class _$ChatThread extends $AsyncNotifier<ChatThreadState> {
  late final _$args = ref.$arg as String;
  String get conversationId => _$args;

  FutureOr<ChatThreadState> build(String conversationId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ChatThreadState>, ChatThreadState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ChatThreadState>, ChatThreadState>,
              AsyncValue<ChatThreadState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(ChatStart)
final chatStartProvider = ChatStartProvider._();

final class ChatStartProvider
    extends $NotifierProvider<ChatStart, ChatStartState> {
  ChatStartProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatStartProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatStartHash();

  @$internal
  @override
  ChatStart create() => ChatStart();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChatStartState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChatStartState>(value),
    );
  }
}

String _$chatStartHash() => r'c1dd7c3573e7a728a8e42f76d09923cd33ac566d';

abstract class _$ChatStart extends $Notifier<ChatStartState> {
  ChatStartState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ChatStartState, ChatStartState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ChatStartState, ChatStartState>,
              ChatStartState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
