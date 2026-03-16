import '../entities/group.dart';

abstract class GroupRepository {
  Future<Group> createGroup({required String groupName, String? description, String? profilePicture, bool isPublic = false, required List<String> memberIds});
  Future<List<Group>> getMyGroups();
  Future<Group> getGroup(String groupId);
  Future<Group> updateGroup(String groupId, {String? groupName, String? description, String? profilePicture, bool? isPublic});
  Future<List<GroupMember>> getGroupMembers(String groupId);
  Future<void> addMembers(String groupId, List<String> userIds);
  Future<void> removeMember(String groupId, String userId);
  Future<void> leaveGroup(String groupId);
  Future<void> promoteToAdmin(String groupId, String userId);
  Future<void> demoteAdmin(String groupId, String userId);
}
