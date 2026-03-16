import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/domain/entities/user.dart';
import '../datasources/profile_remote_datasource.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.read(profileRemoteDatasourceProvider));
});

class ProfileRepository {
  final ProfileRemoteDatasource _remote;

  ProfileRepository(this._remote);

  Future<User> getMyProfile() => _remote.getMyProfile();

  Future<User> updateProfile({String? displayName, String? bio, String? avatarUrl}) => _remote.updateProfile(displayName: displayName, bio: bio, avatarUrl: avatarUrl);

  Future<void> changePassword({required String currentPassword, required String newPassword}) => _remote.changePassword(currentPassword: currentPassword, newPassword: newPassword);

  Future<User> getUserById(String userId) => _remote.getUserById(userId);

  Future<void> blockUser(String userId) => _remote.blockUser(userId);
}
