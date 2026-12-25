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

String _$conversationsHash() => r'afc35e6f76c41e0ea91d8da08530413cb8c5449c';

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

/// Unread messages in the user's conversations as [side]: the badge on the
/// Account tab and on its chat rows. There is no live connection, so it is
/// refreshed when the Account tab opens and after a chat is read.

@ProviderFor(chatUnread)
final chatUnreadProvider = ChatUnreadFamily._();

/// Unread messages in the user's conversations as [side]: the badge on the
/// Account tab and on its chat rows. There is no live connection, so it is
/// refreshed when the Account tab opens and after a chat is read.

final class ChatUnreadProvider
    extends $FunctionalProvider<AsyncValue<int>, int, FutureOr<int>>
    with $FutureModifier<int>, $FutureProvider<int> {
  /// Unread messages in the user's conversations as [side]: the badge on the
  /// Account tab and on its chat rows. There is no live connection, so it is
  /// refreshed when the Account tab opens and after a chat is read.
  ChatUnreadProvider._({
    required ChatUnreadFamily super.from,
    required ChatSide super.argument,
  }) : super(
         retry: null,
         name: r'chatUnreadProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$chatUnreadHash();

  @override
  String toString() {
    return r'chatUnreadProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<int> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int> create(Ref ref) {
    final argument = this.argument as ChatSide;
    return chatUnread(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ChatUnreadProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$chatUnreadHash() => r'fa9c9a690e7cb342430d3a2ce9e05ea92924e308';

/// Unread messages in the user's conversations as [side]: the badge on the
/// Account tab and on its chat rows. There is no live connection, so it is
/// refreshed when the Account tab opens and after a chat is read.

final class ChatUnreadFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<int>, ChatSide> {
  ChatUnreadFamily._()
    : super(
        retry: null,
        name: r'chatUnreadProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Unread messages in the user's conversations as [side]: the badge on the
  /// Account tab and on its chat rows. There is no live connection, so it is
  /// refreshed when the Account tab opens and after a chat is read.

  ChatUnreadProvider call(ChatSide side) =>
      ChatUnreadProvider._(argument: side, from: this);

  @override
  String toString() => r'chatUnreadProvider';
}

/// Unread chat messages for the Account tab: the customer's chats plus, for
/// an approved seller or a shop's staff, the shop's.

@ProviderFor(chatUnreadTotal)
final chatUnreadTotalProvider = ChatUnreadTotalProvider._();

/// Unread chat messages for the Account tab: the customer's chats plus, for
/// an approved seller or a shop's staff, the shop's.

final class ChatUnreadTotalProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// Unread chat messages for the Account tab: the customer's chats plus, for
  /// an approved seller or a shop's staff, the shop's.
  ChatUnreadTotalProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatUnreadTotalProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatUnreadTotalHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return chatUnreadTotal(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$chatUnreadTotalHash() => r'94a92255be315e8aa75f8bb4656b29a1b6485782';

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

String _$chatThreadHash() => r'86472ec78f90735261545d00bea390bfdf53cc7f';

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

String _$chatStartHash() => r'8974e508ddf9fd165f3f87216db40518eaf9d520';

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
