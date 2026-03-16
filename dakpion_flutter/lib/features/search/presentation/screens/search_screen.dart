import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/avatar_widget.dart';
import '../../../auth/domain/entities/user.dart';
import '../../../chat/data/repositories/chat_repository_impl.dart';
import '../providers/search_provider.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    ref.read(searchProvider.notifier).clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchProvider);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Search users...', border: InputBorder.none),
          onChanged: (q) => ref.read(searchProvider.notifier).onQueryChanged(q),
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _controller.clear();
                ref.read(searchProvider.notifier).clear();
              },
            ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.users.isEmpty
          ? Center(
              child: Text(state.query.length < 2 ? 'Type to search users' : 'No users found', style: TextStyle(color: Colors.grey[500])),
            )
          : ListView.builder(
              itemCount: state.users.length,
              itemBuilder: (context, index) {
                final user = state.users[index];
                return _UserTile(user: user, onTap: () => _startConversation(user));
              },
            ),
    );
  }

  Future<void> _startConversation(User user) async {
    try {
      final repo = ref.read(chatRepositoryProvider);
      final conversation = await repo.getOrCreatePrivateConversation(user.id);
      if (mounted) {
        context.push('/chat/${conversation.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }
}

class _UserTile extends StatelessWidget {
  final User user;
  final VoidCallback onTap;

  const _UserTile({required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: AvatarWidget(imageUrl: user.avatarUrl, name: user.displayName, size: 44, isOnline: user.status == 'online'),
      title: Text(user.displayName),
      subtitle: Text('@${user.username}', style: TextStyle(color: Colors.grey[500])),
      onTap: onTap,
    );
  }
}
