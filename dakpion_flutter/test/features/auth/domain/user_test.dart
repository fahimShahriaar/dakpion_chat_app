import 'package:flutter_test/flutter_test.dart';
import 'package:dakpion_chat/features/auth/domain/entities/user.dart';

void main() {
  group('User Entity', () {
    test('creates user with required fields', () {
      final user = User(id: '1', username: 'testuser', email: 'test@example.com', displayName: 'Test User', createdAt: DateTime(2024, 1, 1));

      expect(user.id, '1');
      expect(user.username, 'testuser');
      expect(user.email, 'test@example.com');
      expect(user.displayName, 'Test User');
      expect(user.status, 'offline');
      expect(user.role, 'user');
      expect(user.isEmailVerified, false);
    });

    test('copyWith updates specified fields', () {
      final user = User(id: '1', username: 'testuser', email: 'test@example.com', displayName: 'Test User', createdAt: DateTime(2024, 1, 1));

      final updated = user.copyWith(displayName: 'Updated Name', bio: 'Hello world', status: 'online');

      expect(updated.displayName, 'Updated Name');
      expect(updated.bio, 'Hello world');
      expect(updated.status, 'online');
      // Unchanged fields
      expect(updated.id, '1');
      expect(updated.username, 'testuser');
      expect(updated.email, 'test@example.com');
    });
  });
}
