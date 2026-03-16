import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/group.dart';
import '../../domain/repositories/group_repository.dart';
import '../datasources/group_remote_datasource.dart';

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  return GroupRepositoryImpl(ref.read(groupRemoteDatasourceProvider));
});

class GroupRepositoryImpl implements GroupRepository {
  final GroupRemoteDatasource _remote;

  GroupRepositoryImpl(this._remote);

  @override
  Future<Group> createGroup({required String groupName, String? description, String? profilePicture, bool isPublic = false, required List<String> memberIds}) {
    return _remote.createGroup(groupName: groupName, description: description, profilePicture: profilePicture, isPublic: isPublic, memberIds: memberIds);
  }

  @override
  Future<List<Group>> getMyGroups() => _remote.getMyGroups();

  @override
  Future<Group> getGroup(String groupId) => _remote.getGroup(groupId);

  @override
  Future<Group> updateGroup(String groupId, {String? groupName, String? description, String? profilePicture, bool? isPublic}) {
    return _remote.updateGroup(groupId, groupName: groupName, description: description, profilePicture: profilePicture, isPublic: isPublic);
  }

  @override
  Future<List<GroupMember>> getGroupMembers(String groupId) => _remote.getGroupMembers(groupId);

  @override
  Future<void> addMembers(String groupId, List<String> userIds) => _remote.addMembers(groupId, userIds);

  @override
  Future<void> removeMember(String groupId, String userId) => _remote.removeMember(groupId, userId);

  @override
  Future<void> leaveGroup(String groupId) => _remote.leaveGroup(groupId);

  @override
  Future<void> promoteToAdmin(String groupId, String userId) => _remote.promoteToAdmin(groupId, userId);

  @override
  Future<void> demoteAdmin(String groupId, String userId) => _remote.demoteAdmin(groupId, userId);
}
