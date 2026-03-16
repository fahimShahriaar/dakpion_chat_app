import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/repositories/profile_repository_impl.dart';

final profileProvider = StateNotifierProvider<ProfileNotifier, ProfileState>((ref) {
  return ProfileNotifier(ref);
});

class ProfileState {
  final User? user;
  final bool isLoading;
  final bool isSaving;
  final String? error;
  final String? successMessage;

  const ProfileState({this.user, this.isLoading = false, this.isSaving = false, this.error, this.successMessage});

  ProfileState copyWith({User? user, bool? isLoading, bool? isSaving, String? error, String? successMessage}) {
    return ProfileState(user: user ?? this.user, isLoading: isLoading ?? this.isLoading, isSaving: isSaving ?? this.isSaving, error: error, successMessage: successMessage);
  }
}

class ProfileNotifier extends StateNotifier<ProfileState> {
  final Ref _ref;

  ProfileNotifier(this._ref) : super(const ProfileState()) {
    loadProfile();
  }

  Future<void> loadProfile() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = _ref.read(profileRepositoryProvider);
      final user = await repo.getMyProfile();
      state = state.copyWith(user: user, isLoading: false);
      _ref.read(authProvider.notifier).updateUser(user);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> updateProfile({String? displayName, String? bio, String? avatarUrl}) async {
    state = state.copyWith(isSaving: true, error: null, successMessage: null);
    try {
      final repo = _ref.read(profileRepositoryProvider);
      final user = await repo.updateProfile(displayName: displayName, bio: bio, avatarUrl: avatarUrl);
      state = state.copyWith(user: user, isSaving: false, successMessage: 'Profile updated');
      _ref.read(authProvider.notifier).updateUser(user);
    } catch (e) {
      state = state.copyWith(isSaving: false, error: e.toString());
    }
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    state = state.copyWith(isSaving: true, error: null, successMessage: null);
    try {
      final repo = _ref.read(profileRepositoryProvider);
      await repo.changePassword(currentPassword: currentPassword, newPassword: newPassword);
      state = state.copyWith(isSaving: false, successMessage: 'Password changed');
    } catch (e) {
      state = state.copyWith(isSaving: false, error: e.toString());
    }
  }
}
