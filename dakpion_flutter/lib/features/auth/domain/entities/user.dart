class User {
  final String id;
  final String username;
  final String email;
  final String displayName;
  final String? avatarUrl;
  final String? bio;
  final String status; // 'online' | 'offline' | 'away'
  final DateTime? lastSeen;
  final String role;
  final bool isEmailVerified;
  final DateTime createdAt;

  const User({required this.id, required this.username, required this.email, required this.displayName, this.avatarUrl, this.bio, this.status = 'offline', this.lastSeen, this.role = 'user', this.isEmailVerified = false, required this.createdAt});

  User copyWith({String? displayName, String? avatarUrl, String? bio, String? status, DateTime? lastSeen}) {
    return User(id: id, username: username, email: email, displayName: displayName ?? this.displayName, avatarUrl: avatarUrl ?? this.avatarUrl, bio: bio ?? this.bio, status: status ?? this.status, lastSeen: lastSeen ?? this.lastSeen, role: role, isEmailVerified: isEmailVerified, createdAt: createdAt);
  }
}
