import '../../domain/entities/conversation.dart';

class ConversationModel extends Conversation {
  const ConversationModel({required super.id, required super.type, required super.participants, super.lastMessage, super.unreadCount, super.isMuted, super.muteUntil, required super.createdAt, required super.updatedAt, super.groupId, super.groupName, super.groupAvatar});

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    final participantsList = (json['participants'] as List?)?.map((p) => ParticipantModel.fromJson(p is Map<String, dynamic> ? p : {'user': p})).toList() ?? [];

    LastMessageModel? lastMsg;
    if (json['last_message'] != null && json['last_message'] is Map) {
      lastMsg = LastMessageModel.fromJson(json['last_message']);
    }

    return ConversationModel(
      id: json['_id'] ?? json['id'] ?? '',
      type: json['type'] ?? 'private',
      participants: participantsList,
      lastMessage: lastMsg,
      unreadCount: json['unread_count'] ?? 0,
      isMuted: json['is_muted'] ?? false,
      muteUntil: json['mute_until'] != null ? DateTime.tryParse(json['mute_until']) : null,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
      groupId: json['group']?['_id'] ?? json['group_id'],
      groupName: json['group']?['name'],
      groupAvatar: json['group']?['avatar_url'],
    );
  }

  Map<String, dynamic> toJson() => {'_id': id, 'type': type, 'unread_count': unreadCount, 'is_muted': isMuted, 'createdAt': createdAt.toIso8601String(), 'updatedAt': updatedAt.toIso8601String()};
}

class ParticipantModel extends Participant {
  const ParticipantModel({required super.userId, required super.displayName, super.avatarUrl, super.role});

  factory ParticipantModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map ? json['user'] : json;
    return ParticipantModel(userId: user['_id'] ?? user['id'] ?? '', displayName: user['display_name'] ?? user['username'] ?? '', avatarUrl: user['avatar_url'], role: json['role']);
  }
}

class LastMessageModel extends LastMessage {
  const LastMessageModel({required super.id, required super.senderId, required super.type, super.content, required super.createdAt});

  factory LastMessageModel.fromJson(Map<String, dynamic> json) {
    return LastMessageModel(id: json['_id'] ?? '', senderId: json['sender'] is Map ? json['sender']['_id'] ?? '' : json['sender'] ?? '', type: json['type'] ?? 'text', content: json['content'], createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now());
  }
}
