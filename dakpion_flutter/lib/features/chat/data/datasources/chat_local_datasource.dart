import '../../../../core/services/local_db_service.dart';
import '../models/message_model.dart';
import '../models/conversation_model.dart';

class ChatLocalDatasource {
  // ─── Conversations ────────────────────────────────────────
  List<ConversationModel> getCachedConversations() {
    return LocalDbService.getAllConversations().map((e) => ConversationModel.fromJson(e)).toList();
  }

  Future<void> cacheConversations(List<ConversationModel> conversations) async {
    for (final conv in conversations) {
      await LocalDbService.saveConversation(conv.id, {'_id': conv.id, 'type': conv.type, 'unread_count': conv.unreadCount, 'createdAt': conv.createdAt.toIso8601String(), 'updatedAt': conv.updatedAt.toIso8601String()});
    }
  }

  // ─── Messages ─────────────────────────────────────────────
  List<MessageModel> getCachedMessages(String conversationId) {
    return LocalDbService.getMessagesForConversation(conversationId).map((e) => MessageModel.fromJson(e)).toList();
  }

  Future<void> cacheMessages(List<MessageModel> messages) async {
    for (final msg in messages) {
      await LocalDbService.saveMessage(msg.id, {
        '_id': msg.id,
        'conversation': msg.conversationId,
        'sender': msg.senderId,
        'type': msg.type,
        'content': msg.content,
        'sequence_number': msg.sequenceNumber,
        'client_message_id': msg.clientMessageId,
        'is_edited': msg.isEdited,
        'deleted_for_everyone': msg.isDeletedForEveryone,
        'createdAt': msg.createdAt.toIso8601String(),
      });
    }
  }

  Future<void> cacheMessage(MessageModel message) async {
    await cacheMessages([message]);
  }
}
