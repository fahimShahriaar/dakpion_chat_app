import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_remote_datasource.dart';
import '../datasources/chat_local_datasource.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepositoryImpl(remote: ref.read(chatRemoteDatasourceProvider), local: ChatLocalDatasource());
});

class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDatasource _remote;
  final ChatLocalDatasource _local;

  ChatRepositoryImpl({required ChatRemoteDatasource remote, required ChatLocalDatasource local})
      : _remote = remote,
        _local = local;

  @override
  Future<List<Conversation>> getConversations({int page = 1, int limit = 20}) async {
    try {
      final conversations = await _remote.getConversations(page: page, limit: limit);
      await _local.cacheConversations(conversations);
      return conversations;
    } catch (_) {
      // Fallback to local cache
      return _local.getCachedConversations();
    }
  }

  @override
  Future<Conversation> getOrCreatePrivateConversation(String participantId) async {
    return await _remote.createPrivateConversation(participantId);
  }

  @override
  Future<Conversation> getConversation(String id) async {
    return await _remote.getConversation(id);
  }

  @override
  Future<void> muteConversation(String id, bool muted, {DateTime? muteUntil}) async {
    await _remote.muteConversation(id, muted, muteUntil);
  }

  @override
  Future<List<Message>> getMessages(String conversationId, {String? before, String? after, int limit = 50}) async {
    try {
      final messages = await _remote.getMessages(conversationId, before: before, after: after, limit: limit);
      await _local.cacheMessages(messages);
      return messages;
    } catch (_) {
      return _local.getCachedMessages(conversationId);
    }
  }

  @override
  Future<Message> sendMessage({required String conversationId, required String content, required String type, required String clientMessageId, String? replyTo, String? mediaId, List<String>? mentions, Map<String, double>? location}) async {
    final msg = await _remote.sendMessage(conversationId: conversationId, content: content, type: type, clientMessageId: clientMessageId, replyTo: replyTo, mediaId: mediaId, mentions: mentions, location: location);
    await _local.cacheMessage(msg);
    return msg;
  }

  @override
  Future<Message> editMessage(String conversationId, String messageId, String content) async {
    return await _remote.editMessage(conversationId, messageId, content);
  }

  @override
  Future<void> deleteMessage(String conversationId, String messageId, bool forEveryone) async {
    await _remote.deleteMessage(conversationId, messageId, forEveryone);
  }

  @override
  Future<void> markRead(String conversationId, String messageId) async {
    await _remote.markRead(conversationId, messageId);
  }

  @override
  Future<void> addReaction(String conversationId, String messageId, String emoji) async {
    await _remote.addReaction(conversationId, messageId, emoji);
  }

  @override
  Future<void> removeReaction(String conversationId, String messageId, String emoji) async {
    await _remote.removeReaction(conversationId, messageId, emoji);
  }

  @override
  Future<void> pinMessage(String conversationId, String messageId) async {
    await _remote.pinMessage(conversationId, messageId);
  }

  @override
  Future<void> unpinMessage(String conversationId, String messageId) async {
    await _remote.unpinMessage(conversationId, messageId);
  }
}
