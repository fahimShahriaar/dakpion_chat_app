import '../entities/conversation.dart';
import '../entities/message.dart';

abstract class ChatRepository {
  Future<List<Conversation>> getConversations({int page = 1, int limit = 20});
  Future<Conversation> getOrCreatePrivateConversation(String participantId);
  Future<Conversation> getConversation(String id);
  Future<void> muteConversation(String id, bool muted, {DateTime? muteUntil});
  Future<List<Message>> getMessages(String conversationId, {String? before, String? after, int limit = 50});
  Future<Message> sendMessage({required String conversationId, required String content, required String type, required String clientMessageId, String? replyTo, String? mediaId, List<String>? mentions, Map<String, double>? location});
  Future<Message> editMessage(String conversationId, String messageId, String content);
  Future<void> deleteMessage(String conversationId, String messageId, bool forEveryone);
  Future<void> markRead(String conversationId, String messageId);
  Future<void> addReaction(String conversationId, String messageId, String emoji);
  Future<void> removeReaction(String conversationId, String messageId, String emoji);
  Future<void> pinMessage(String conversationId, String messageId);
  Future<void> unpinMessage(String conversationId, String messageId);
}
