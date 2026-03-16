import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/services/local_db_service.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/services/secure_storage_service.dart';
import '../../../../core/services/socket_service.dart';
import '../../domain/entities/user.dart';
import '../../data/repositories/auth_repository_impl.dart';

// ─── Auth State ────────────────────────────────────────────
enum AuthStatus { initial, authenticated, unauthenticated, loading }

class AuthState {
  final AuthStatus status;
  final User? user;
  final String? error;

  const AuthState({this.status = AuthStatus.initial, this.user, this.error});

  AuthState copyWith({AuthStatus? status, User? user, String? error}) {
    return AuthState(status: status ?? this.status, user: user ?? this.user, error: error);
  }
}

// ─── Provider ──────────────────────────────────────────────
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;

  AuthNotifier(this._ref) : super(const AuthState()) {
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    try {
      final repo = _ref.read(authRepositoryProvider);
      final user = await repo.getCurrentUser();
      if (user != null) {
        state = AuthState(status: AuthStatus.authenticated, user: user);
        _ref.read(socketServiceProvider).connect();
      } else {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    } catch (_) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> login({required String email, required String password}) async {
    state = state.copyWith(status: AuthStatus.loading, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      final deviceId = const Uuid().v4();
      final fcmToken = await PushNotificationService.getToken();
      final result = await repo.login(email: email, password: password, deviceId: deviceId, deviceToken: fcmToken);
      state = AuthState(status: AuthStatus.authenticated, user: result.user);
      await _ref.read(socketServiceProvider).connect();
    } catch (e) {
      state = state.copyWith(status: AuthStatus.unauthenticated, error: e.toString());
      rethrow;
    }
  }

  Future<void> register({required String username, required String email, required String password, required String displayName}) async {
    state = state.copyWith(status: AuthStatus.loading, error: null);
    try {
      final repo = _ref.read(authRepositoryProvider);
      await repo.register(username: username, email: email, password: password, displayName: displayName);
      // After register, auto-login
      await login(email: email, password: password);
    } catch (e) {
      state = state.copyWith(status: AuthStatus.unauthenticated, error: e.toString());
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      final repo = _ref.read(authRepositoryProvider);
      final storage = _ref.read(secureStorageProvider);
      final deviceId = await storage.getDeviceId() ?? '';
      _ref.read(socketServiceProvider).disconnect();
      await repo.logout(deviceId);
      await LocalDbService.clearAll();
    } catch (_) {
      // Logout even if API fails
    }
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void updateUser(User user) {
    state = state.copyWith(user: user);
  }
}
