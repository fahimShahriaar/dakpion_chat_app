import '../../domain/entities/group.dart';

class GroupModel extends Group {
  const GroupModel({required super.id, required super.groupName, super.description, super.profilePicture, required super.createdBy, super.inviteLink, super.maxMembers, super.isPublic, super.members, super.memberCount, required super.createdAt, required super.updatedAt});

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    final groupInfo = json['group_info'] as Map<String, dynamic>? ?? {};
    final participantsList = json['participants'] as List<dynamic>? ?? [];

    final members = participantsList.map((p) {
      final participant = p as Map<String, dynamic>;
      final user = participant['user_id'];
      return GroupMember(
        userId: user is Map ? (user['_id'] ?? '') : (user ?? '').toString(),
        displayName: user is Map ? (user['display_name'] ?? user['username'] ?? '') : '',
        avatarUrl: user is Map ? user['avatar_url'] : null,
        role: participant['role'] ?? 'member',
        joinedAt: DateTime.tryParse(participant['joined_at']?.toString() ?? '') ?? DateTime.now(),
      );
    }).toList();

    return GroupModel(
      id: json['_id'] ?? json['id'] ?? '',
      groupName: groupInfo['group_name'] ?? 'Group',
      description: groupInfo['description'],
      profilePicture: groupInfo['profile_picture'],
      createdBy: groupInfo['created_by'] is Map ? groupInfo['created_by']['_id'] : (groupInfo['created_by'] ?? '').toString(),
      inviteLink: groupInfo['invite_link'],
      maxMembers: groupInfo['max_members'] ?? 500,
      isPublic: groupInfo['is_public'] ?? false,
      members: members,
      memberCount: json['member_count'] ?? members.length,
      createdAt: DateTime.tryParse(json['created_at'] ?? json['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updated_at'] ?? json['updatedAt'] ?? '') ?? DateTime.now(),
    );
  }
}

class GroupMemberModel extends GroupMember {
  const GroupMemberModel({required super.userId, required super.displayName, super.avatarUrl, required super.role, required super.joinedAt});

  factory GroupMemberModel.fromJson(Map<String, dynamic> json) {
    final user = json['user_id'];
    return GroupMemberModel(
      userId: user is Map ? (user['_id'] ?? '') : (user ?? '').toString(),
      displayName: user is Map ? (user['display_name'] ?? user['username'] ?? '') : '',
      avatarUrl: user is Map ? user['avatar_url'] : null,
      role: json['role'] ?? 'member',
      joinedAt: DateTime.tryParse(json['joined_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
