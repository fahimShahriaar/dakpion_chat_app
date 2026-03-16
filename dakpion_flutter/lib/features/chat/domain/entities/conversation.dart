class Conversation {
  final String id;
  final String type; // 'private' | 'group'
  final List<Participant> participants;
  final LastMessage? lastMessage;
  final int unreadCount;
  final bool isMuted;
  final DateTime? muteUntil;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Populated for group conversations
  final String? groupId;
  final String? groupName;
  final String? groupAvatar;

  const Conversation({required this.id, required this.type, required this.participants, this.lastMessage, this.unreadCount = 0, this.isMuted = false, this.muteUntil, required this.createdAt, required this.updatedAt, this.groupId, this.groupName, this.groupAvatar});

  /// For private chats, get the other participant.
  Participant? otherParticipant(String currentUserId) {
    if (type != 'private') return null;
    return participants.where((p) => p.userId != currentUserId).firstOrNull;
  }

  String displayName(String currentUserId) {
    if (type == 'group') return groupName ?? 'Group';
    final other = otherParticipant(currentUserId);
    return other?.displayName ?? 'Chat';
  }

  String? displayAvatar(String currentUserId) {
    if (type == 'group') return groupAvatar;
    return otherParticipant(currentUserId)?.avatarUrl;
  }
}

class Participant {
  final String userId;
  final String displayName;
  final String? avatarUrl;
  final String? role;

  const Participant({required this.userId, required this.displayName, this.avatarUrl, this.role});
}

class LastMessage {
  final String id;
  final String senderId;
  final String type;
  final String? content;
  final DateTime createdAt;

  const LastMessage({required this.id, required this.senderId, required this.type, this.content, required this.createdAt});
}
