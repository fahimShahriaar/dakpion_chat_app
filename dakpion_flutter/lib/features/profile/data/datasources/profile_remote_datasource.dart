import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/data/models/user_model.dart';

final profileRemoteDatasourceProvider = Provider<ProfileRemoteDatasource>((ref) {
  return ProfileRemoteDatasource(ref.read(dioProvider));
});

class ProfileRemoteDatasource {
  final Dio _dio;

  ProfileRemoteDatasource(this._dio);

  Future<UserModel> getMyProfile() async {
    try {
      final response = await _dio.get(ApiConstants.usersMe);
      return UserModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<UserModel> updateProfile({String? displayName, String? bio, String? avatarUrl}) async {
    try {
      final response = await _dio.put(ApiConstants.usersMe, data: {if (displayName != null) 'display_name': displayName, if (bio != null) 'bio': bio, if (avatarUrl != null) 'avatar_url': avatarUrl});
      return UserModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    try {
      await _dio.put(ApiConstants.usersMePassword, data: {'current_password': currentPassword, 'new_password': newPassword});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<UserModel> getUserById(String userId) async {
    try {
      final response = await _dio.get(ApiConstants.userById(userId));
      return UserModel.fromJson(response.data['data']);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> blockUser(String userId) async {
    try {
      await _dio.post(ApiConstants.blockUser(userId));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
