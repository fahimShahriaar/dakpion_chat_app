import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/secure_storage_service.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/user_model.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(remoteDatasource: ref.read(authRemoteDatasourceProvider), secureStorage: ref.read(secureStorageProvider));
});

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDatasource _remoteDatasource;
  final SecureStorageService _secureStorage;

  AuthRepositoryImpl({required AuthRemoteDatasource remoteDatasource, required SecureStorageService secureStorage}) : _remoteDatasource = remoteDatasource, _secureStorage = secureStorage;

  @override
  Future<AuthResult> register({required String username, required String email, required String password, required String displayName}) async {
    final data = await _remoteDatasource.register(username: username, email: email, password: password, displayName: displayName);
    return _parseAuthResult(data);
  }

  @override
  Future<AuthResult> login({required String email, required String password, required String deviceId, String? deviceToken}) async {
    final data = await _remoteDatasource.login(email: email, password: password, deviceId: deviceId, deviceToken: deviceToken);
    final result = _parseAuthResult(data);
    await _persistAuth(result, deviceId);
    return result;
  }

  @override
  Future<AuthResult> refreshToken(String refreshToken) async {
    final data = await _remoteDatasource.refreshToken(refreshToken);
    return _parseAuthResult(data);
  }

  @override
  Future<void> logout(String deviceId) async {
    await _remoteDatasource.logout(deviceId);
    await _secureStorage.clearAll();
  }

  @override
  Future<void> logoutAll() async {
    await _remoteDatasource.logoutAll();
    await _secureStorage.clearAll();
  }

  @override
  Future<void> forgotPassword(String email) async {
    await _remoteDatasource.forgotPassword(email);
  }

  @override
  Future<void> resetPassword({required String token, required String password}) async {
    await _remoteDatasource.resetPassword(token: token, password: password);
  }

  @override
  Future<User?> getCurrentUser() async {
    final token = await _secureStorage.getAccessToken();
    if (token == null) return null;
    return await _remoteDatasource.getMe();
  }

  AuthResult _parseAuthResult(Map<String, dynamic> data) {
    final user = UserModel.fromJson(data['user']);
    final tokens = data['tokens'];
    return AuthResult(user: user, accessToken: tokens['access_token'], refreshToken: tokens['refresh_token']);
  }

  Future<void> _persistAuth(AuthResult result, String deviceId) async {
    await _secureStorage.saveTokens(accessToken: result.accessToken, refreshToken: result.refreshToken);
    await _secureStorage.saveUserId(result.user.id);
    await _secureStorage.saveDeviceId(deviceId);
  }
}
