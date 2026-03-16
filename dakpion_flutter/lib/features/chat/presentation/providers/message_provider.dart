import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/socket_events.dart';
import '../../../../core/services/socket_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/repositories/chat_repository_impl.dart';
import '../../domain/entities/message.dart';

/// Family provider keyed by conversationId.
final messageProvider = StateNotifierProvider.family<MessageNotifier, MessageState, String>((ref, conversationId) {
  return MessageNotifier(ref, conversationId);
});

class MessageState {
  final List<Message> messages;
  final bool isLoading;
  final bool hasMore;
  final String? error;
  final Message? replyingTo;
  final Map<String, bool> typingUsers; // userId → isTyping

  const MessageState({this.messages = const [], this.isLoading = false, this.hasMore = true, this.error, this.replyingTo, this.typingUsers = const {}});

  MessageState copyWith({List<Message>? messages, bool? isLoading, bool? hasMore, String? error, Message? replyingTo, bool clearReply = false, Map<String, bool>? typingUsers}) {
    return MessageState(messages: messages ?? this.messages, isLoading: isLoading ?? this.isLoading, hasMore: hasMore ?? this.hasMore, error: error, replyingTo: clearReply ? null : (replyingTo ?? this.replyingTo), typingUsers: typingUsers ?? this.typingUsers);
  }
}

class MessageNotifier extends StateNotifier<MessageState> {
  final Ref _ref;
  final String conversationId;
  final List<StreamSubscription> _subs = [];

  MessageNotifier(this._ref, this.conversationId) : super(const MessageState()) {
    _init();
  }

  void _init() {
    loadMessages();
    _listenToSocket();
    // Join conversation room
    final socket = _ref.read(socketServiceProvider);
    socket.emit(SocketEvents.conversationJoin, {'conversation_id': conversationId});
  }

  void _listenToSocket() {
    final socket = _ref.read(socketServiceProvider);

    _subs.add(
      socket.on(SocketEvents.messageNew).listen((data) {
        if (data['conversation_id'] == conversationId || data['message']?['conversation'] == conversationId) {
          final msg = _parseMessage(data['message'] ?? data);
          if (msg != null) {
            _addMessage(msg);
            // Send delivered acknowledgment
            socket.emit(SocketEvents.messageDelivered, {
              'conversation_id': conversationId,
              'message_ids': [msg.id],
            });
          }
        }
      }),
    );

    _subs.add(
      socket.on(SocketEvents.messageEdited).listen((data) {
        if (data['conversation_id'] == conversationId) {
          final edited = data['message'];
          if (edited != null) {
            _updateMessage(edited['_id'], (m) => m.copyWith(content: edited['content'], isEdited: true));
          }
        }
      }),
    );

    _subs.add(
      socket.on(SocketEvents.messageDeleted).listen((data) {
        if (data['conversation_id'] == conversationId) {
          if (data['for_everyone'] == true) {
            _updateMessage(data['message_id'], (m) => m.copyWith(isDeletedForEveryone: true));
          }
        }
      }),
    );

    _subs.add(
      socket.on(SocketEvents.messageStatus).listen((data) {
        if (data['conversation_id'] == conversationId) {
          final status = data['status'];
          final userId = data['user_id'];
          // Update delivery status for relevant messages
          if (status == 'read' && data['message_id'] != null) {
            _updateMessage(data['message_id'], (m) {
              return m.copyWith(
                sendStatus: MessageSendStatus.read,
                deliveryStatus: [
                  ...m.deliveryStatus,
                  DeliveryStatus(userId: userId, status: 'read', timestamp: DateTime.now()),
                ],
              );
            });
          }
        }
      }),
    );

    _subs.add(
      socket.on(SocketEvents.messageReaction).listen((data) {
        if (data['conversation_id'] == conversationId) {
          _updateMessage(data['message_id'], (m) {
            final reactions = List<Reaction>.from(m.reactions)..add(Reaction(userId: data['user_id'], emoji: data['emoji'], timestamp: DateTime.now()));
            return m.copyWith(reactions: reactions);
          });
        }
      }),
    );

    _subs.add(
      socket.on(SocketEvents.typingUpdate).listen((data) {
        if (data['conversation_id'] == conversationId) {
          final typing = Map<String, bool>.from(state.typingUsers);
          typing[data['user_id']] = data['is_typing'] ?? false;
          // Remove false entries
          typing.removeWhere((_, v) => !v);
          state = state.copyWith(typingUsers: typing);
        }
      }),
    );
  }

  Future<void> loadMessages() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(chatRepositoryProvider);
      final messages = await repo.getMessages(conversationId);
      state = state.copyWith(messages: messages, isLoading: false, hasMore: messages.length >= 50);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading || state.messages.isEmpty) return;
    state = state.copyWith(isLoading: true);
    try {
      final repo = _ref.read(chatRepositoryProvider);
      final oldest = state.messages.first;
      final older = await repo.getMessages(conversationId, before: oldest.id);
      state = state.copyWith(messages: [...older, ...state.messages], isLoading: false, hasMore: older.length >= 50);
    } catch (e) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> sendMessage({required String content, String type = 'text', String? replyTo, String? mediaId}) async {
    final clientMessageId = const Uuid().v4();
    final currentUser = _ref.read(authProvider).user;
    if (currentUser == null) return;

    // Optimistic insert
    final optimistic = Message(id: clientMessageId, conversationId: conversationId, senderId: currentUser.id, type: type, content: content, clientMessageId: clientMessageId, replyToId: replyTo, createdAt: DateTime.now(), sendStatus: MessageSendStatus.sending);
    _addMessage(optimistic);
    state = state.copyWith(clearReply: true);

    try {
      // Also send via WebSocket for real-time
      final socket = _ref.read(socketServiceProvider);
      socket.emit(SocketEvents.messageSend, {'conversation_id': conversationId, 'content': content, 'message_type': type, 'client_message_id': clientMessageId, if (replyTo != null) 'reply_to': replyTo, if (mediaId != null) 'media': mediaId}, (response) {
        if (response is Map && response['success'] == true) {
          final serverMsg = _parseMessage(response['message']);
          if (serverMsg != null) {
            // Replace optimistic message with server version
            final updated = List<Message>.from(state.messages);
            final idx = updated.indexWhere((m) => m.id == clientMessageId);
            if (idx >= 0) {
              updated[idx] = serverMsg;
            }
            state = state.copyWith(messages: updated);
          }
        } else {
          _updateMessage(clientMessageId, (m) => m.copyWith(sendStatus: MessageSendStatus.failed));
        }
      });
    } catch (_) {
      _updateMessage(clientMessageId, (m) => m.copyWith(sendStatus: MessageSendStatus.failed));
    }
  }

  Future<void> editMessage(String messageId, String content) async {
    final repo = _ref.read(chatRepositoryProvider);
    await repo.editMessage(conversationId, messageId, content);
    _updateMessage(messageId, (m) => m.copyWith(content: content, isEdited: true));
  }

  Future<void> deleteMessage(String messageId, {bool forEveryone = true}) async {
    final repo = _ref.read(chatRepositoryProvider);
    await repo.deleteMessage(conversationId, messageId, forEveryone);
    if (forEveryone) {
      _updateMessage(messageId, (m) => m.copyWith(isDeletedForEveryone: true));
    } else {
      final updated = List<Message>.from(state.messages)..removeWhere((m) => m.id == messageId);
      state = state.copyWith(messages: updated);
    }
  }

  Future<void> markRead(String messageId) async {
    final repo = _ref.read(chatRepositoryProvider);
    await repo.markRead(conversationId, messageId);
    final socket = _ref.read(socketServiceProvider);
    socket.emit(SocketEvents.messageRead, {'conversation_id': conversationId, 'message_id': messageId});
  }

  Future<void> addReaction(String messageId, String emoji) async {
    final repo = _ref.read(chatRepositoryProvider);
    await repo.addReaction(conversationId, messageId, emoji);
  }

  void startTyping() {
    _ref.read(socketServiceProvider).emit(SocketEvents.typingStart, {'conversation_id': conversationId});
  }

  void stopTyping() {
    _ref.read(socketServiceProvider).emit(SocketEvents.typingStop, {'conversation_id': conversationId});
  }

  void setReplyTo(Message message) {
    state = state.copyWith(replyingTo: message);
  }

  void clearReply() {
    state = state.copyWith(clearReply: true);
  }

  // ─── Helpers ──────────────────────────────────────────────
  void _addMessage(Message msg) {
    final updated = List<Message>.from(state.messages)..add(msg);
    state = state.copyWith(messages: updated);
  }

  void _updateMessage(String id, Message Function(Message) updater) {
    final updated = state.messages.map((m) {
      if (m.id == id) return updater(m);
      return m;
    }).toList();
    state = state.copyWith(messages: updated);
  }

  Message? _parseMessage(dynamic data) {
    if (data == null) return null;
    try {
      final json = Map<String, dynamic>.from(data);
      return Message(
        id: json['_id'] ?? json['id'] ?? '',
        conversationId: json['conversation'] is Map ? json['conversation']['_id'] : json['conversation'] ?? conversationId,
        senderId: json['sender'] is Map ? json['sender']['_id'] : json['sender'] ?? '',
        type: json['type'] ?? 'text',
        content: json['content'],
        sequenceNumber: json['sequence_number'] ?? 0,
        clientMessageId: json['client_message_id'],
        createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
        sendStatus: MessageSendStatus.sent,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    final socket = _ref.read(socketServiceProvider);
    socket.emit(SocketEvents.conversationLeave, {'conversation_id': conversationId});
    super.dispose();
  }
}
