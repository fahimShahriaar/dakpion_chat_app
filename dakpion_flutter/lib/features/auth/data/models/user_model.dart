import '../../domain/entities/user.dart';

class UserModel extends User {
  const UserModel({required super.id, required super.username, required super.email, required super.displayName, super.avatarUrl, super.bio, super.status, super.lastSeen, super.role, super.isEmailVerified, required super.createdAt});

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['_id'] ?? json['id'] ?? '',
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      displayName: json['display_name'] ?? json['username'] ?? '',
      avatarUrl: json['avatar_url'],
      bio: json['bio'],
      status: json['status'] ?? 'offline',
      lastSeen: json['last_seen'] != null ? DateTime.tryParse(json['last_seen']) : null,
      role: json['role'] ?? 'user',
      isEmailVerified: json['is_email_verified'] ?? false,
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'_id': id, 'username': username, 'email': email, 'display_name': displayName, 'avatar_url': avatarUrl, 'bio': bio, 'status': status, 'last_seen': lastSeen?.toIso8601String(), 'role': role, 'is_email_verified': isEmailVerified, 'createdAt': createdAt.toIso8601String()};
  }
}
