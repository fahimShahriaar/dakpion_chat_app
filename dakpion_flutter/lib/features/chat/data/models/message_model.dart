import '../../domain/entities/message.dart';

class MessageModel extends Message {
  const MessageModel({
    required super.id,
    required super.conversationId,
    required super.senderId,
    required super.type,
    super.content,
    super.sequenceNumber,
    super.clientMessageId,
    super.deliveryStatus,
    super.reactions,
    super.replyToId,
    super.replyTo,
    super.forwardedFrom,
    super.mentions,
    super.mediaId,
    super.mediaUrl,
    super.mediaThumbnail,
    super.location,
    super.isEdited,
    super.editedAt,
    super.isDeletedForEveryone,
    super.isPinned,
    required super.createdAt,
    super.sendStatus,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    final deliveryList = (json['delivery_status'] as List?)?.map((d) => DeliveryStatus(userId: d['user'] ?? '', status: d['status'] ?? 'sent', timestamp: DateTime.tryParse(d['timestamp'] ?? '') ?? DateTime.now())).toList() ?? [];

    final reactionList = (json['reactions'] as List?)?.map((r) => Reaction(userId: r['user'] ?? '', emoji: r['emoji'] ?? '', timestamp: DateTime.tryParse(r['timestamp'] ?? '') ?? DateTime.now())).toList() ?? [];

    final mentionList = (json['mentions'] as List?)?.map((m) => m is String ? m : m['_id']?.toString() ?? '').toList() ?? [];

    MessageLocation? loc;
    if (json['location'] != null) {
      loc = MessageLocation(lat: (json['location']['lat'] ?? 0).toDouble(), lng: (json['location']['lng'] ?? 0).toDouble());
    }

    return MessageModel(
      id: json['_id'] ?? json['id'] ?? '',
      conversationId: json['conversation'] is Map ? json['conversation']['_id'] ?? '' : json['conversation'] ?? '',
      senderId: json['sender'] is Map ? json['sender']['_id'] ?? '' : json['sender'] ?? '',
      type: json['type'] ?? 'text',
      content: json['content'],
      sequenceNumber: json['sequence_number'] ?? 0,
      clientMessageId: json['client_message_id'],
      deliveryStatus: deliveryList,
      reactions: reactionList,
      replyToId: json['reply_to'] is Map ? json['reply_to']['_id'] : json['reply_to'],
      mentions: mentionList,
      mediaId: json['media'] is Map ? json['media']['_id'] : json['media'],
      mediaUrl: json['media'] is Map ? json['media']['url'] : null,
      mediaThumbnail: json['media'] is Map ? json['media']['thumbnail_url'] : null,
      location: loc,
      isEdited: json['is_edited'] ?? false,
      editedAt: json['edited_at'] != null ? DateTime.tryParse(json['edited_at']) : null,
      isDeletedForEveryone: json['deleted_for_everyone'] ?? false,
      isPinned: json['is_pinned'] ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      sendStatus: MessageSendStatus.sent,
    );
  }

  Map<String, dynamic> toJson() => {
    '_id': id,
    'conversation': conversationId,
    'sender': senderId,
    'type': type,
    'content': content,
    'sequence_number': sequenceNumber,
    'client_message_id': clientMessageId,
    'is_edited': isEdited,
    'deleted_for_everyone': isDeletedForEveryone,
    'is_pinned': isPinned,
    'createdAt': createdAt.toIso8601String(),
  };
}
