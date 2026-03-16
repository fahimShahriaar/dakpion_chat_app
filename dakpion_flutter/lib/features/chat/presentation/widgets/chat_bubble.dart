import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/message.dart';

class ChatBubble extends StatelessWidget {
  final Message message;
  final bool isMe;
  final VoidCallback? onReply;
  final void Function(String emoji)? onReact;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const ChatBubble({super.key, required this.message, required this.isMe, this.onReply, this.onReact, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    if (message.isDeletedForEveryone) {
      return _buildDeletedBubble(context);
    }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () => _showContextMenu(context),
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isMe
                ? AppColors.bubbleSent
                : Theme.of(context).brightness == Brightness.dark
                ? AppColors.bubbleReceivedDark
                : AppColors.bubbleReceived,
            borderRadius: BorderRadius.only(topLeft: const Radius.circular(16), topRight: const Radius.circular(16), bottomLeft: Radius.circular(isMe ? 16 : 4), bottomRight: Radius.circular(isMe ? 4 : 16)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Reply reference
              if (message.replyTo != null) _buildReplyRef(context),

              // Media content
              if (message.type == 'image' && message.mediaUrl != null) _buildImageContent(),
              if (message.type == 'video' && message.mediaThumbnail != null) _buildVideoThumbnail(),
              if (message.type == 'audio') _buildAudioContent(context),
              if (message.type == 'file') _buildFileContent(context),
              if (message.type == 'location' && message.location != null) _buildLocationContent(context),

              // Text content
              if (message.content != null && message.content!.isNotEmpty) Text(message.content!, style: TextStyle(color: isMe ? Colors.white : null, fontSize: 15)),

              const SizedBox(height: 3),

              // Bottom row: edited + time + status
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (message.isEdited)
                    Text(
                      'edited ',
                      style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: isMe ? Colors.white.withOpacity(0.7) : Colors.grey),
                    ),
                  Text(AppDateUtils.formatMessageTime(message.createdAt), style: TextStyle(fontSize: 11, color: isMe ? Colors.white.withOpacity(0.7) : Colors.grey)),
                  if (isMe) ...[const SizedBox(width: 3), _buildStatusIcon()],
                ],
              ),

              // Reactions
              if (message.reactions.isNotEmpty) _buildReactions(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeletedBubble(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.block, size: 16, color: Colors.grey[500]),
            const SizedBox(width: 6),
            Text(
              'This message was deleted',
              style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReplyRef(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: isMe ? Colors.white.withOpacity(0.15) : Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: isMe ? Colors.white54 : AppColors.primary, width: 3)),
      ),
      child: Text(
        message.replyTo?.content ?? '📎 Attachment',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, color: isMe ? Colors.white70 : Colors.grey[600]),
      ),
    );
  }

  Widget _buildImageContent() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CachedNetworkImage(
        imageUrl: message.mediaUrl!,
        placeholder: (_, __) => Container(
          height: 200,
          color: Colors.grey[300],
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: (_, __, ___) => Container(height: 200, color: Colors.grey[300], child: const Icon(Icons.broken_image, size: 40)),
        fit: BoxFit.cover,
      ),
    );
  }

  Widget _buildVideoThumbnail() {
    return Stack(
      alignment: Alignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: CachedNetworkImage(imageUrl: message.mediaThumbnail!, height: 200, fit: BoxFit.cover),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
          child: const Icon(Icons.play_arrow, color: Colors.white, size: 30),
        ),
      ],
    );
  }

  Widget _buildAudioContent(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.audiotrack, color: isMe ? Colors.white : AppColors.primary, size: 20),
        const SizedBox(width: 8),
        Text('Audio message', style: TextStyle(color: isMe ? Colors.white : null)),
      ],
    );
  }

  Widget _buildFileContent(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.insert_drive_file, color: isMe ? Colors.white : AppColors.primary, size: 24),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            message.content ?? 'File',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: isMe ? Colors.white : null),
          ),
        ),
      ],
    );
  }

  Widget _buildLocationContent(BuildContext context) {
    return Container(
      height: 120,
      decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(8)),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.location_on, color: AppColors.error, size: 30),
            Text('${message.location!.lat.toStringAsFixed(4)}, ${message.location!.lng.toStringAsFixed(4)}', style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIcon() {
    switch (message.sendStatus) {
      case MessageSendStatus.sending:
        return const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white70));
      case MessageSendStatus.sent:
        return const Icon(Icons.check, size: 14, color: Colors.white70);
      case MessageSendStatus.delivered:
        return const Icon(Icons.done_all, size: 14, color: AppColors.delivered);
      case MessageSendStatus.read:
        return const Icon(Icons.done_all, size: 14, color: AppColors.read);
      case MessageSendStatus.failed:
        return const Icon(Icons.error_outline, size: 14, color: AppColors.error);
    }
  }

  Widget _buildReactions(BuildContext context) {
    // Group reactions by emoji
    final grouped = <String, int>{};
    for (final r in message.reactions) {
      grouped[r.emoji] = (grouped[r.emoji] ?? 0) + 1;
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 4,
        children: grouped.entries.map((entry) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: isMe ? Colors.white.withOpacity(0.2) : Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)),
            child: Text('${entry.key} ${entry.value}', style: const TextStyle(fontSize: 12)),
          );
        }).toList(),
      ),
    );
  }

  void _showContextMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onReply != null)
              ListTile(
                leading: const Icon(Icons.reply),
                title: const Text('Reply'),
                onTap: () {
                  Navigator.pop(ctx);
                  onReply!();
                },
              ),
            ListTile(
              leading: const Icon(Icons.emoji_emotions_outlined),
              title: const Text('React'),
              onTap: () {
                Navigator.pop(ctx);
                _showReactionPicker(context);
              },
            ),
            if (onEdit != null)
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit'),
                onTap: () {
                  Navigator.pop(ctx);
                  onEdit!();
                },
              ),
            if (onDelete != null)
              ListTile(
                leading: const Icon(Icons.delete, color: AppColors.error),
                title: const Text('Delete', style: TextStyle(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(ctx);
                  onDelete!();
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showReactionPicker(BuildContext context) {
    const reactions = ['👍', '❤️', '😂', '😮', '😢', '🙏'];
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: reactions
                .map(
                  (emoji) => GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      onReact?.call(emoji);
                    },
                    child: Text(emoji, style: const TextStyle(fontSize: 30)),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}
