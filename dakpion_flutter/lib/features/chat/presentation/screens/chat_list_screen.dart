import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/widgets/avatar_widget.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/conversation.dart';
import '../providers/chat_list_provider.dart';
import '../providers/socket_provider.dart';

class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      ref.read(chatListProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatListProvider);
    final currentUser = ref.watch(authProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () => context.push('/search')),
          PopupMenuButton(
            itemBuilder: (_) => [const PopupMenuItem(value: 'settings', child: Text('Settings')), const PopupMenuItem(value: 'profile', child: Text('Profile'))],
            onSelected: (value) {
              if (value == 'settings') context.push('/settings');
              if (value == 'profile') context.push('/profile');
            },
          ),
        ],
      ),
      body: chatState.isLoading && chatState.conversations.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : chatState.conversations.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: () => ref.read(chatListProvider.notifier).refresh(),
              child: ListView.builder(
                controller: _scrollController,
                itemCount: chatState.conversations.length + (chatState.hasMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == chatState.conversations.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  return _ChatListTile(conversation: chatState.conversations[index], currentUserId: currentUser?.id ?? '');
                },
              ),
            ),
      floatingActionButton: FloatingActionButton(onPressed: () => context.push('/new-chat'), child: const Icon(Icons.chat)),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.chat_bubble_outline, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text('No conversations yet', style: TextStyle(fontSize: 18, color: Colors.grey[600])),
          const SizedBox(height: 8),
          Text('Start a new chat to begin messaging', style: TextStyle(color: Colors.grey[500])),
        ],
      ),
    );
  }
}

class _ChatListTile extends ConsumerWidget {
  final Conversation conversation;
  final String currentUserId;

  const _ChatListTile({required this.conversation, required this.currentUserId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = conversation.displayName(currentUserId);
    final avatar = conversation.displayAvatar(currentUserId);
    final lastMsg = conversation.lastMessage;

    // Check presence for private chats
    final otherUser = conversation.otherParticipant(currentUserId);
    final presence = otherUser != null ? ref.watch(presenceProvider)[otherUser.userId] : null;

    return ListTile(
      leading: AvatarWidget(imageUrl: avatar, name: name, size: 52, isOnline: presence?.status == 'online'),
      title: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: lastMsg != null
          ? Text(
              lastMsg.type == 'text' ? lastMsg.content ?? '' : '📎 ${lastMsg.type}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: conversation.unreadCount > 0 ? Theme.of(context).textTheme.bodyLarge?.color : Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6), fontWeight: conversation.unreadCount > 0 ? FontWeight.w500 : FontWeight.normal),
            )
          : null,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (lastMsg != null) Text(AppDateUtils.formatChatListTime(lastMsg.createdAt), style: TextStyle(fontSize: 12, color: conversation.unreadCount > 0 ? AppColors.primary : Colors.grey)),
          const SizedBox(height: 4),
          if (conversation.unreadCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              child: Text(
                conversation.unreadCount > 99 ? '99+' : '${conversation.unreadCount}',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          if (conversation.isMuted) ...[const SizedBox(height: 2), const Icon(Icons.volume_off, size: 16, color: Colors.grey)],
        ],
      ),
      onTap: () => context.push('/chat/${conversation.id}'),
    );
  }
}
