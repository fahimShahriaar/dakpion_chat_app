import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../models/group_model.dart';

final groupRemoteDatasourceProvider = Provider<GroupRemoteDatasource>((ref) {
  return GroupRemoteDatasource(ref.read(dioProvider));
});

class GroupRemoteDatasource {
  final Dio _dio;

  GroupRemoteDatasource(this._dio);

  Future<GroupModel> createGroup({required String groupName, String? description, String? profilePicture, bool isPublic = false, required List<String> memberIds}) async {
    try {
      final response = await _dio.post(ApiConstants.groups, data: {'group_name': groupName, if (description != null) 'description': description, if (profilePicture != null) 'profile_picture': profilePicture, 'is_public': isPublic, 'member_ids': memberIds});
      return GroupModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<List<GroupModel>> getMyGroups() async {
    try {
      final response = await _dio.get(ApiConstants.myGroups);
      final list = response.data['data'] as List<dynamic>;
      return list.map((e) => GroupModel.fromJson(e)).toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<GroupModel> getGroup(String groupId) async {
    try {
      final response = await _dio.get(ApiConstants.groupById(groupId));
      return GroupModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<GroupModel> updateGroup(String groupId, {String? groupName, String? description, String? profilePicture, bool? isPublic}) async {
    try {
      final response = await _dio.put(ApiConstants.groupById(groupId), data: {if (groupName != null) 'group_name': groupName, if (description != null) 'description': description, if (profilePicture != null) 'profile_picture': profilePicture, if (isPublic != null) 'is_public': isPublic});
      return GroupModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<List<GroupMemberModel>> getGroupMembers(String groupId) async {
    try {
      final response = await _dio.get(ApiConstants.groupMembers(groupId));
      final list = response.data['data'] as List<dynamic>;
      return list.map((e) => GroupMemberModel.fromJson(e)).toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> addMembers(String groupId, List<String> userIds) async {
    try {
      await _dio.post(ApiConstants.groupMembers(groupId), data: {'user_ids': userIds});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> removeMember(String groupId, String userId) async {
    try {
      await _dio.delete(ApiConstants.removeGroupMember(groupId, userId));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> leaveGroup(String groupId) async {
    try {
      await _dio.post(ApiConstants.leaveGroup(groupId));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> promoteToAdmin(String groupId, String userId) async {
    try {
      await _dio.post(ApiConstants.promoteMember(groupId, userId), data: {'user_id': userId});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> demoteAdmin(String groupId, String userId) async {
    try {
      await _dio.post(ApiConstants.demoteMember(groupId, userId), data: {'user_id': userId});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
