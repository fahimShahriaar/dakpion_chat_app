import '../entities/user.dart';

abstract class AuthRepository {
  Future<AuthResult> register({required String username, required String email, required String password, required String displayName});

  Future<AuthResult> login({required String email, required String password, required String deviceId, String? deviceToken});

  Future<AuthResult> refreshToken(String refreshToken);

  Future<void> logout(String deviceId);

  Future<void> logoutAll();

  Future<void> forgotPassword(String email);

  Future<void> resetPassword({required String token, required String password});

  Future<User?> getCurrentUser();
}

class AuthResult {
  final User user;
  final String accessToken;
  final String refreshToken;

  const AuthResult({required this.user, required this.accessToken, required this.refreshToken});
}
