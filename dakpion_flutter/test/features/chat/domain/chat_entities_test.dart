import 'package:flutter_test/flutter_test.dart';
import 'package:dakpion_chat/features/chat/domain/entities/message.dart';
import 'package:dakpion_chat/features/chat/domain/entities/conversation.dart';

void main() {
  group('Message Entity', () {
    test('creates message with required fields', () {
      final msg = Message(id: 'msg1', conversationId: 'conv1', senderId: 'user1', type: 'text', content: 'Hello', createdAt: DateTime(2024, 1, 1));

      expect(msg.id, 'msg1');
      expect(msg.type, 'text');
      expect(msg.content, 'Hello');
      expect(msg.sendStatus, MessageSendStatus.sent);
      expect(msg.reactions, isEmpty);
      expect(msg.isEdited, false);
      expect(msg.isDeletedForEveryone, false);
    });

    test('copyWith preserves unchanged fields', () {
      final msg = Message(id: 'msg1', conversationId: 'conv1', senderId: 'user1', type: 'text', content: 'Hello', createdAt: DateTime(2024, 1, 1));

      final edited = msg.copyWith(content: 'Updated', isEdited: true);

      expect(edited.content, 'Updated');
      expect(edited.isEdited, true);
      expect(edited.id, 'msg1');
      expect(edited.senderId, 'user1');
    });

    test('message with reactions', () {
      final msg = Message(
        id: 'msg1',
        conversationId: 'conv1',
        senderId: 'user1',
        type: 'text',
        createdAt: DateTime(2024, 1, 1),
        reactions: [
          Reaction(userId: 'u2', emoji: '👍', timestamp: DateTime.now()),
          Reaction(userId: 'u3', emoji: '❤️', timestamp: DateTime.now()),
        ],
      );

      expect(msg.reactions.length, 2);
      expect(msg.reactions[0].emoji, '👍');
    });
  });

  group('Conversation Entity', () {
    test('displayName for private chat', () {
      final conv = Conversation(
        id: 'conv1',
        type: 'private',
        participants: [
          const Participant(userId: 'me', displayName: 'Me'),
          const Participant(userId: 'other', displayName: 'John Doe'),
        ],
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 1),
      );

      expect(conv.displayName('me'), 'John Doe');
      expect(conv.displayName('other'), 'Me');
    });

    test('displayName for group chat', () {
      final conv = Conversation(id: 'conv2', type: 'group', participants: const [], groupName: 'Team Chat', createdAt: DateTime(2024, 1, 1), updatedAt: DateTime(2024, 1, 1));

      expect(conv.displayName('me'), 'Team Chat');
    });

    test('otherParticipant returns null for groups', () {
      final conv = Conversation(id: 'conv2', type: 'group', participants: const [], createdAt: DateTime(2024, 1, 1), updatedAt: DateTime(2024, 1, 1));

      expect(conv.otherParticipant('me'), isNull);
    });

    test('unread count tracking', () {
      final conv = Conversation(id: 'conv1', type: 'private', participants: const [], unreadCount: 5, createdAt: DateTime(2024, 1, 1), updatedAt: DateTime(2024, 1, 1));

      expect(conv.unreadCount, 5);
    });
  });
}
