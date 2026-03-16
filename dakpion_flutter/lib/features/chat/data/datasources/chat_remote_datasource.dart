import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';

final chatRemoteDatasourceProvider = Provider<ChatRemoteDatasource>((ref) {
  return ChatRemoteDatasource(ref.read(dioProvider));
});

class ChatRemoteDatasource {
  final Dio _dio;

  ChatRemoteDatasource(this._dio);

  // ─── Conversations ────────────────────────────────────────
  Future<List<ConversationModel>> getConversations({int page = 1, int limit = 20}) async {
    try {
      final response = await _dio.get(ApiConstants.conversations, queryParameters: {'page': page, 'limit': limit});
      final list = response.data['data']['conversations'] as List;
      return list.map((e) => ConversationModel.fromJson(e)).toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<ConversationModel> createPrivateConversation(String participantId) async {
    try {
      final response = await _dio.post(ApiConstants.conversationsPrivate, data: {'participant_id': participantId});
      return ConversationModel.fromJson(response.data['data']['conversation']);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<ConversationModel> getConversation(String id) async {
    try {
      final response = await _dio.get(ApiConstants.conversationById(id));
      return ConversationModel.fromJson(response.data['data']['conversation']);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> muteConversation(String id, bool muted, DateTime? muteUntil) async {
    try {
      await _dio.put(ApiConstants.muteConversation(id), data: {'muted': muted, if (muteUntil != null) 'mute_until': muteUntil.toIso8601String()});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  // ─── Messages ─────────────────────────────────────────────
  Future<List<MessageModel>> getMessages(String conversationId, {String? before, String? after, int limit = 50}) async {
    try {
      final response = await _dio.get(ApiConstants.messages(conversationId), queryParameters: {'limit': limit, if (before != null) 'before': before, if (after != null) 'after': after});
      final list = response.data['data']['messages'] as List;
      return list.map((e) => MessageModel.fromJson(e)).toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<MessageModel> sendMessage({required String conversationId, required String content, required String type, required String clientMessageId, String? replyTo, String? mediaId, List<String>? mentions, Map<String, double>? location}) async {
    try {
      final response = await _dio.post(
        ApiConstants.messages(conversationId),
        data: {'content': content, 'type': type, 'client_message_id': clientMessageId, if (replyTo != null) 'reply_to': replyTo, if (mediaId != null) 'media': mediaId, if (mentions != null) 'mentions': mentions, if (location != null) 'location': location},
      );
      return MessageModel.fromJson(response.data['data']['message']);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<MessageModel> editMessage(String conversationId, String messageId, String content) async {
    try {
      final response = await _dio.put(ApiConstants.messageById(conversationId, messageId), data: {'content': content});
      return MessageModel.fromJson(response.data['data']['message']);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> deleteMessage(String conversationId, String messageId, bool forEveryone) async {
    try {
      await _dio.delete(ApiConstants.messageById(conversationId, messageId), data: {'for_everyone': forEveryone});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> markRead(String conversationId, String messageId) async {
    try {
      await _dio.put(ApiConstants.markRead(conversationId), data: {'message_id': messageId});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> addReaction(String conversationId, String messageId, String emoji) async {
    try {
      await _dio.post(ApiConstants.messageReactions(conversationId, messageId), data: {'emoji': emoji});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> removeReaction(String conversationId, String messageId, String emoji) async {
    try {
      await _dio.delete(ApiConstants.messageReactions(conversationId, messageId), data: {'emoji': emoji});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> pinMessage(String conversationId, String messageId) async {
    try {
      await _dio.post(ApiConstants.pinMessage(conversationId, messageId));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> unpinMessage(String conversationId, String messageId) async {
    try {
      await _dio.delete(ApiConstants.pinMessage(conversationId, messageId));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
