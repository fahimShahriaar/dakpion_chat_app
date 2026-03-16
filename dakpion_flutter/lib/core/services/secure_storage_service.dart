import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/app_constants.dart';

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

class SecureStorageService {
  final _storage = const FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));

  // ─── Tokens ──────────────────────────────────────────────
  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    await _storage.write(key: AppConstants.accessTokenKey, value: accessToken);
    await _storage.write(key: AppConstants.refreshTokenKey, value: refreshToken);
  }

  Future<String?> getAccessToken() => _storage.read(key: AppConstants.accessTokenKey);

  Future<String?> getRefreshToken() => _storage.read(key: AppConstants.refreshTokenKey);

  // ─── User ────────────────────────────────────────────────
  Future<void> saveUserId(String id) => _storage.write(key: AppConstants.userIdKey, value: id);

  Future<String?> getUserId() => _storage.read(key: AppConstants.userIdKey);

  // ─── Device ──────────────────────────────────────────────
  Future<void> saveDeviceId(String id) => _storage.write(key: AppConstants.deviceIdKey, value: id);

  Future<String?> getDeviceId() => _storage.read(key: AppConstants.deviceIdKey);

  // ─── Clear ───────────────────────────────────────────────
  Future<void> clearAll() => _storage.deleteAll();
}
