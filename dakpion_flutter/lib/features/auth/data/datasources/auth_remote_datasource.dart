import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/app_exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../models/user_model.dart';

final authRemoteDatasourceProvider = Provider<AuthRemoteDatasource>((ref) {
  return AuthRemoteDatasource(ref.read(dioProvider));
});

class AuthRemoteDatasource {
  final Dio _dio;

  AuthRemoteDatasource(this._dio);

  Future<Map<String, dynamic>> register({required String username, required String email, required String password, required String displayName}) async {
    try {
      final response = await _dio.post(ApiConstants.register, data: {'username': username, 'email': email, 'password': password, 'display_name': displayName});
      return response.data['data'];
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> login({required String email, required String password, required String deviceId, String? deviceToken}) async {
    try {
      final response = await _dio.post(ApiConstants.login, data: {'email': email, 'password': password, 'device_id': deviceId, 'device_type': 'mobile', if (deviceToken != null) 'device_token': deviceToken});
      return response.data['data'];
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> refreshToken(String refreshToken) async {
    try {
      final response = await _dio.post(ApiConstants.refreshToken, data: {'refresh_token': refreshToken});
      return response.data['data'];
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> logout(String deviceId) async {
    try {
      await _dio.post(ApiConstants.logout, data: {'device_id': deviceId});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> logoutAll() async {
    try {
      await _dio.post(ApiConstants.logoutAll);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _dio.post(ApiConstants.forgotPassword, data: {'email': email});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<void> resetPassword({required String token, required String password}) async {
    try {
      await _dio.post(ApiConstants.resetPassword, data: {'token': token, 'password': password});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<UserModel> getMe() async {
    try {
      final response = await _dio.get(ApiConstants.usersMe);
      return UserModel.fromJson(response.data['data']['user']);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}
