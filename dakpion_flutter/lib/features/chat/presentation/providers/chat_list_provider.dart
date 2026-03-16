import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/socket_events.dart';
import '../../../../core/services/socket_service.dart';
import '../../data/repositories/chat_repository_impl.dart';
import '../../domain/entities/conversation.dart';

final chatListProvider = StateNotifierProvider<ChatListNotifier, ChatListState>((ref) {
  return ChatListNotifier(ref);
});

class ChatListState {
  final List<Conversation> conversations;
  final bool isLoading;
  final bool hasMore;
  final String? error;

  const ChatListState({this.conversations = const [], this.isLoading = false, this.hasMore = true, this.error});

  ChatListState copyWith({List<Conversation>? conversations, bool? isLoading, bool? hasMore, String? error}) {
    return ChatListState(conversations: conversations ?? this.conversations, isLoading: isLoading ?? this.isLoading, hasMore: hasMore ?? this.hasMore, error: error);
  }
}

class ChatListNotifier extends StateNotifier<ChatListState> {
  final Ref _ref;
  int _page = 1;
  StreamSubscription? _newMessageSub;

  ChatListNotifier(this._ref) : super(const ChatListState()) {
    loadConversations();
    _listenToSocket();
  }

  void _listenToSocket() {
    final socket = _ref.read(socketServiceProvider);
    _newMessageSub = socket.on(SocketEvents.messageNew).listen((_) {
      // Refresh conversation list when new message arrives
      refresh();
    });
  }

  Future<void> loadConversations() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(chatRepositoryProvider);
      final conversations = await repo.getConversations(page: _page);
      state = state.copyWith(conversations: _page == 1 ? conversations : [...state.conversations, ...conversations], isLoading: false, hasMore: conversations.length >= 20);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading) return;
    _page++;
    await loadConversations();
  }

  Future<void> refresh() async {
    _page = 1;
    state = state.copyWith(hasMore: true);
    await loadConversations();
  }

  @override
  void dispose() {
    _newMessageSub?.cancel();
    super.dispose();
  }
}
