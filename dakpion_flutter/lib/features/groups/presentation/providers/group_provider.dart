import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/group_repository_impl.dart';
import '../../domain/entities/group.dart';

// ─── Group List Provider ───────────────────────────────────
final groupListProvider = StateNotifierProvider<GroupListNotifier, GroupListState>((ref) {
  return GroupListNotifier(ref);
});

class GroupListState {
  final List<Group> groups;
  final bool isLoading;
  final String? error;

  const GroupListState({this.groups = const [], this.isLoading = false, this.error});

  GroupListState copyWith({List<Group>? groups, bool? isLoading, String? error}) {
    return GroupListState(groups: groups ?? this.groups, isLoading: isLoading ?? this.isLoading, error: error);
  }
}

class GroupListNotifier extends StateNotifier<GroupListState> {
  final Ref _ref;

  GroupListNotifier(this._ref) : super(const GroupListState()) {
    loadGroups();
  }

  Future<void> loadGroups() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(groupRepositoryProvider);
      final groups = await repo.getMyGroups();
      state = state.copyWith(groups: groups, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refresh() => loadGroups();
}

// ─── Group Detail Provider ─────────────────────────────────
final groupDetailProvider = StateNotifierProvider.family<GroupDetailNotifier, GroupDetailState, String>((ref, groupId) {
  return GroupDetailNotifier(ref, groupId);
});

class GroupDetailState {
  final Group? group;
  final List<GroupMember> members;
  final bool isLoading;
  final String? error;

  const GroupDetailState({this.group, this.members = const [], this.isLoading = false, this.error});

  GroupDetailState copyWith({Group? group, List<GroupMember>? members, bool? isLoading, String? error}) {
    return GroupDetailState(group: group ?? this.group, members: members ?? this.members, isLoading: isLoading ?? this.isLoading, error: error);
  }
}

class GroupDetailNotifier extends StateNotifier<GroupDetailState> {
  final Ref _ref;
  final String groupId;

  GroupDetailNotifier(this._ref, this.groupId) : super(const GroupDetailState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(groupRepositoryProvider);
      final group = await repo.getGroup(groupId);
      final members = await repo.getGroupMembers(groupId);
      state = state.copyWith(group: group, members: members, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> updateGroup({String? groupName, String? description, String? profilePicture, bool? isPublic}) async {
    try {
      final repo = _ref.read(groupRepositoryProvider);
      final updated = await repo.updateGroup(groupId, groupName: groupName, description: description, profilePicture: profilePicture, isPublic: isPublic);
      state = state.copyWith(group: updated);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> addMembers(List<String> userIds) async {
    final repo = _ref.read(groupRepositoryProvider);
    await repo.addMembers(groupId, userIds);
    await load();
  }

  Future<void> removeMember(String userId) async {
    final repo = _ref.read(groupRepositoryProvider);
    await repo.removeMember(groupId, userId);
    state = state.copyWith(members: state.members.where((m) => m.userId != userId).toList());
  }

  Future<void> leaveGroup() async {
    final repo = _ref.read(groupRepositoryProvider);
    await repo.leaveGroup(groupId);
  }

  Future<void> promoteToAdmin(String userId) async {
    final repo = _ref.read(groupRepositoryProvider);
    await repo.promoteToAdmin(groupId, userId);
    await load();
  }

  Future<void> demoteAdmin(String userId) async {
    final repo = _ref.read(groupRepositoryProvider);
    await repo.demoteAdmin(groupId, userId);
    await load();
  }
}
