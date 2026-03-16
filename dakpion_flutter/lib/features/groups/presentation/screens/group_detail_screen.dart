import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../shared/widgets/avatar_widget.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/group.dart';
import '../providers/group_provider.dart';

class GroupDetailScreen extends ConsumerWidget {
  final String groupId;

  const GroupDetailScreen({super.key, required this.groupId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(groupDetailProvider(groupId));
    final currentUserId = ref.watch(authProvider).user?.id ?? '';

    if (state.isLoading && state.group == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final group = state.group;
    if (group == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Group not found')),
      );
    }

    final isOwner = group.isOwner(currentUserId);
    final isAdmin = group.isAdmin(currentUserId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Info'),
        actions: [if (isAdmin) IconButton(icon: const Icon(Icons.edit), onPressed: () => _showEditDialog(context, ref, group))],
      ),
      body: ListView(
        children: [
          // Group header
          Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                AvatarWidget(imageUrl: group.profilePicture, name: group.groupName, size: 80),
                const SizedBox(height: 12),
                Text(group.groupName, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                if (group.description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    group.description!,
                    style: TextStyle(color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 8),
                Text('${state.members.length} members', style: TextStyle(color: Colors.grey[500])),
              ],
            ),
          ),
          const Divider(),

          // Actions
          ListTile(leading: const Icon(Icons.chat), title: const Text('Open Chat'), onTap: () => context.push('/chat/$groupId')),
          if (isAdmin) ListTile(leading: const Icon(Icons.person_add), title: const Text('Add Members'), onTap: () => _addMembers(context, ref)),

          const Divider(),

          // Members
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text('Members', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
          ...state.members.map((member) => _buildMemberTile(context, ref, member, isOwner: isOwner, isAdmin: isAdmin, currentUserId: currentUserId)),

          const Divider(),

          // Leave/Delete
          ListTile(
            leading: const Icon(Icons.exit_to_app, color: AppColors.error),
            title: const Text('Leave Group', style: TextStyle(color: AppColors.error)),
            onTap: () => _confirmLeave(context, ref),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberTile(BuildContext context, WidgetRef ref, GroupMember member, {required bool isOwner, required bool isAdmin, required String currentUserId}) {
    return ListTile(
      leading: AvatarWidget(imageUrl: member.avatarUrl, name: member.displayName, size: 42),
      title: Text(member.displayName),
      subtitle: Text(
        member.role,
        style: TextStyle(
          color: member.role == 'owner'
              ? AppColors.primary
              : member.role == 'admin'
              ? AppColors.accent
              : Colors.grey,
          fontSize: 12,
        ),
      ),
      trailing: member.userId != currentUserId && (isOwner || (isAdmin && member.role == 'member'))
          ? PopupMenuButton(
              itemBuilder: (_) => [
                if (isOwner && member.role == 'member') const PopupMenuItem(value: 'promote', child: Text('Promote to Admin')),
                if (isOwner && member.role == 'admin') const PopupMenuItem(value: 'demote', child: Text('Demote to Member')),
                if (isAdmin || isOwner)
                  const PopupMenuItem(
                    value: 'remove',
                    child: Text('Remove', style: TextStyle(color: AppColors.error)),
                  ),
              ],
              onSelected: (value) async {
                final notifier = ref.read(groupDetailProvider(groupId).notifier);
                switch (value) {
                  case 'promote':
                    await notifier.promoteToAdmin(member.userId);
                    break;
                  case 'demote':
                    await notifier.demoteAdmin(member.userId);
                    break;
                  case 'remove':
                    await notifier.removeMember(member.userId);
                    break;
                }
              },
            )
          : null,
    );
  }

  void _showEditDialog(BuildContext context, WidgetRef ref, Group group) {
    final nameController = TextEditingController(text: group.groupName);
    final descController = TextEditingController(text: group.description ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Group'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Group Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              ref.read(groupDetailProvider(groupId).notifier).updateGroup(groupName: nameController.text.trim(), description: descController.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _addMembers(BuildContext context, WidgetRef ref) {
    // Navigate to user search / selection screen
    context.push('/search?mode=add_member&groupId=$groupId');
  }

  void _confirmLeave(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave Group'),
        content: const Text('Are you sure you want to leave this group?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(groupDetailProvider(groupId).notifier).leaveGroup();
              if (context.mounted) context.go('/chats');
            },
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }
}
