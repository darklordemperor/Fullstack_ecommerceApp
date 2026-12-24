import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/core/session/session_epoch.dart';
import 'package:ecommerce_frontend/features/chat/data/repositories/quick_reply_repository_impl.dart';
import 'package:ecommerce_frontend/features/chat/domain/repositories/quick_reply_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'quick_reply_provider.g.dart';

@riverpod
QuickReplyRepository quickReplyRepository(Ref ref) =>
    QuickReplyRepositoryImpl(ref.watch(dioProvider));

/// The shop's saved answers, in its order.
@riverpod
class QuickReplies extends _$QuickReplies {
  /// The most a shop can save, as the server enforces it.
  static const maxReplies = 20;
  static const maxLength = 300;

  @override
  Future<List<String>> build() {
    ref.watch(sessionEpochProvider);
    return ref.read(quickReplyRepositoryProvider).replies();
  }

  Future<Object?> add(String text) => _save([...?state.value, text]);

  Future<Object?> edit(String old, String text) =>
      _save([for (final reply in state.value ?? const <String>[]) reply == old ? text : reply]);

  Future<Object?> remove(String text) => _save([
    for (final reply in state.value ?? const <String>[])
      if (reply != text) reply,
  ]);

  /// Returns why it failed; null when the list was saved.
  Future<Object?> _save(List<String> replies) async {
    final repository = ref.read(quickReplyRepositoryProvider);
    try {
      final saved = await repository.save(replies);
      if (ref.mounted) state = AsyncData(saved);
      return null;
    } catch (error) {
      return error;
    }
  }
}
