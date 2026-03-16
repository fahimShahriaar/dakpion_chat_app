import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/message.dart';
import '../providers/chat_list_provider.dart';
import '../providers/message_provider.dart';
import '../providers/socket_provider.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/message_input.dart';
import '../widgets/typing_indicator.dart';
import '../../../../shared/widgets/avatar_widget.dart';

class ConversationScreen extends ConsumerStatefulWidget {
  final String conversationId;

  const ConversationScreen({super.key, required this.conversationId});

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final _scrollController = ScrollController();
  bool _showScrollToBottom = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // Mark latest messages as read
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markLatestRead();
    });
  }

  void _onScroll() {
    // Load more when near top
    if (_scrollController.position.pixels <= _scrollController.position.minScrollExtent + 200) {
      ref.read(messageProvider(widget.conversationId).notifier).loadMore();
    }
    // Show/hide scroll-to-bottom button
    final shouldShow = _scrollController.position.pixels < _scrollController.position.maxScrollExtent - 300;
    if (shouldShow != _showScrollToBottom) {
      setState(() => _showScrollToBottom = shouldShow);
    }
  }

  void _markLatestRead() {
    final msgs = ref.read(messageProvider(widget.conversationId)).messages;
    if (msgs.isNotEmpty) {
      ref.read(messageProvider(widget.conversationId).notifier).markRead(msgs.last.id);
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(_scrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final msgState = ref.watch(messageProvider(widget.conversationId));
    final currentUser = ref.watch(authProvider).user;
    final currentUserId = currentUser?.id ?? '';

    // Find conversation from chat list
    final chatState = ref.watch(chatListProvider);
    final conversation = chatState.conversations.where((c) => c.id == widget.conversationId).firstOrNull;

    final otherUser = conversation?.otherParticipant(currentUserId);
    final presence = otherUser != null ? ref.watch(presenceProvider)[otherUser.userId] : null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            AvatarWidget(imageUrl: conversation?.displayAvatar(currentUserId), name: conversation?.displayName(currentUserId) ?? 'Chat', size: 38, isOnline: presence?.status == 'online'),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(conversation?.displayName(currentUserId) ?? 'Chat', style: const TextStyle(fontSize: 16), overflow: TextOverflow.ellipsis),
                  if (presence != null)
                    Text(
                      presence.status == 'online'
                          ? 'Online'
                          : presence.lastSeen != null
                              ? 'Last seen ${AppDateUtils.formatMessageTime(presence.lastSeen!)}'
                              : 'Offline',
                      style: TextStyle(fontSize: 12, color: presence.status == 'online' ? AppColors.online : Colors.grey),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (conversation?.type == 'private')
            IconButton(
              icon: const Icon(Icons.call),
              onPressed: () {
                // Navigate to audio call
              },
            ),
          if (conversation?.type == 'private')
            IconButton(
              icon: const Icon(Icons.videocam),
              onPressed: () {
                // Navigate to video call
              },
            ),
          PopupMenuButton(
            itemBuilder: (_) => [const PopupMenuItem(value: 'mute', child: Text('Mute')), const PopupMenuItem(value: 'search', child: Text('Search')), const PopupMenuItem(value: 'media', child: Text('Media'))],
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: msgState.isLoading && msgState.messages.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : Stack(
                    children: [
                      ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        itemCount: msgState.messages.length,
                        itemBuilder: (context, index) {
                          final msg = msgState.messages[index];
                          final isMe = msg.senderId == currentUserId;

                          // Check if we should show date separator
                          final showDate = index == 0 || !_isSameDay(msg.createdAt, msgState.messages[index - 1].createdAt);

                          return Column(
                            children: [
                              if (showDate) _buildDateSeparator(msg.createdAt),
                              ChatBubble(
                                message: msg,
                                isMe: isMe,
                                onReply: () => ref.read(messageProvider(widget.conversationId).notifier).setReplyTo(msg),
                                onReact: (emoji) => ref.read(messageProvider(widget.conversationId).notifier).addReaction(msg.id, emoji),
                                onEdit: isMe && msg.type == 'text' ? () => _showEditDialog(msg) : null,
                                onDelete: isMe ? () => _confirmDelete(msg.id) : null,
                              ),
                            ],
                          );
                        },
                      ),
                      // Typing indicator
                      if (msgState.typingUsers.isNotEmpty) Positioned(bottom: 0, left: 16, child: TypingIndicator(userIds: msgState.typingUsers.keys.toList())),
                      // Scroll to bottom FAB
                      if (_showScrollToBottom)
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: FloatingActionButton.small(onPressed: _scrollToBottom, child: const Icon(Icons.keyboard_arrow_down)),
                        ),
                    ],
                  ),
          ),
          // Reply preview
          if (msgState.replyingTo != null) _buildReplyPreview(msgState.replyingTo!),
          // Message input
          MessageInput(
            onSend: (content) {
              ref.read(messageProvider(widget.conversationId).notifier).sendMessage(content: content, replyTo: msgState.replyingTo?.id);
              _scrollToBottom();
            },
            onTypingStart: () => ref.read(messageProvider(widget.conversationId).notifier).startTyping(),
            onTypingStop: () => ref.read(messageProvider(widget.conversationId).notifier).stopTyping(),
          ),
        ],
      ),
    );
  }

  Widget _buildDateSeparator(DateTime date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
          child: Text(AppDateUtils.formatMessageTime(date), style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        ),
      ),
    );
  }

  Widget _buildReplyPreview(Message msg) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: const Border(left: BorderSide(color: AppColors.primary, width: 3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Reply to', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                Text(msg.content ?? '📎 ${msg.type}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => ref.read(messageProvider(widget.conversationId).notifier).clearReply()),
        ],
      ),
    );
  }

  void _showEditDialog(Message msg) {
    final controller = TextEditingController(text: msg.content);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Message'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Edit message...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                ref.read(messageProvider(widget.conversationId).notifier).editMessage(msg.id, text);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(String messageId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Message'),
        content: const Text('Delete this message for everyone?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              ref.read(messageProvider(widget.conversationId).notifier).deleteMessage(messageId);
              Navigator.pop(ctx);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
