class Group {
  final String id;
  final String groupName;
  final String? description;
  final String? profilePicture;
  final String createdBy;
  final String? inviteLink;
  final int maxMembers;
  final bool isPublic;
  final List<GroupMember> members;
  final int memberCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Group({required this.id, required this.groupName, this.description, this.profilePicture, required this.createdBy, this.inviteLink, this.maxMembers = 500, this.isPublic = false, this.members = const [], this.memberCount = 0, required this.createdAt, required this.updatedAt});

  Group copyWith({String? groupName, String? description, String? profilePicture, bool? isPublic, List<GroupMember>? members, int? memberCount}) {
    return Group(
      id: id,
      groupName: groupName ?? this.groupName,
      description: description ?? this.description,
      profilePicture: profilePicture ?? this.profilePicture,
      createdBy: createdBy,
      inviteLink: inviteLink,
      maxMembers: maxMembers,
      isPublic: isPublic ?? this.isPublic,
      members: members ?? this.members,
      memberCount: memberCount ?? this.memberCount,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  bool isOwner(String userId) => createdBy == userId;

  bool isAdmin(String userId) {
    final member = members.where((m) => m.userId == userId).firstOrNull;
    return member?.role == 'admin' || member?.role == 'owner';
  }
}

class GroupMember {
  final String userId;
  final String displayName;
  final String? avatarUrl;
  final String role; // 'owner' | 'admin' | 'member'
  final DateTime joinedAt;

  const GroupMember({required this.userId, required this.displayName, this.avatarUrl, required this.role, required this.joinedAt});
}
