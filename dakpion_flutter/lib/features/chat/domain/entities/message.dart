class Message {
  final String id;
  final String conversationId;
  final String senderId;
  final String type; // text, image, video, audio, file, location, emoji, gif
  final String? content;
  final int sequenceNumber;
  final String? clientMessageId;
  final List<DeliveryStatus> deliveryStatus;
  final List<Reaction> reactions;
  final String? replyToId;
  final Message? replyTo;
  final String? forwardedFrom;
  final List<String> mentions;
  final String? mediaId;
  final String? mediaUrl;
  final String? mediaThumbnail;
  final MessageLocation? location;
  final bool isEdited;
  final DateTime? editedAt;
  final bool isDeletedForEveryone;
  final bool isPinned;
  final DateTime createdAt;

  // Local-only state
  final MessageSendStatus sendStatus;

  const Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.type,
    this.content,
    this.sequenceNumber = 0,
    this.clientMessageId,
    this.deliveryStatus = const [],
    this.reactions = const [],
    this.replyToId,
    this.replyTo,
    this.forwardedFrom,
    this.mentions = const [],
    this.mediaId,
    this.mediaUrl,
    this.mediaThumbnail,
    this.location,
    this.isEdited = false,
    this.editedAt,
    this.isDeletedForEveryone = false,
    this.isPinned = false,
    required this.createdAt,
    this.sendStatus = MessageSendStatus.sent,
  });

  Message copyWith({String? content, List<DeliveryStatus>? deliveryStatus, List<Reaction>? reactions, bool? isEdited, DateTime? editedAt, bool? isDeletedForEveryone, bool? isPinned, MessageSendStatus? sendStatus}) {
    return Message(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      type: type,
      content: content ?? this.content,
      sequenceNumber: sequenceNumber,
      clientMessageId: clientMessageId,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      reactions: reactions ?? this.reactions,
      replyToId: replyToId,
      replyTo: replyTo,
      forwardedFrom: forwardedFrom,
      mentions: mentions,
      mediaId: mediaId,
      mediaUrl: mediaUrl,
      mediaThumbnail: mediaThumbnail,
      location: location,
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
      isDeletedForEveryone: isDeletedForEveryone ?? this.isDeletedForEveryone,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt,
      sendStatus: sendStatus ?? this.sendStatus,
    );
  }
}

enum MessageSendStatus { sending, sent, delivered, read, failed }

class DeliveryStatus {
  final String userId;
  final String status; // sent | delivered | read
  final DateTime timestamp;

  const DeliveryStatus({required this.userId, required this.status, required this.timestamp});
}

class Reaction {
  final String userId;
  final String emoji;
  final DateTime timestamp;

  const Reaction({required this.userId, required this.emoji, required this.timestamp});
}

class MessageLocation {
  final double lat;
  final double lng;

  const MessageLocation({required this.lat, required this.lng});
}
