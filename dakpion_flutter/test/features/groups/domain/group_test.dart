import 'package:flutter_test/flutter_test.dart';
import 'package:dakpion_chat/features/groups/domain/entities/group.dart';

void main() {
  group('Group Entity', () {
    test('creates group with members', () {
      final joinedAt = DateTime(2024);
      final group = Group(
        id: 'g1',
        groupName: 'Test Group',
        createdBy: 'user1',
        memberCount: 3,
        members: [
          GroupMember(userId: 'user1', displayName: 'Owner', role: 'owner', joinedAt: joinedAt),
          GroupMember(userId: 'user2', displayName: 'Admin', role: 'admin', joinedAt: joinedAt),
          GroupMember(userId: 'user3', displayName: 'Member', role: 'member', joinedAt: joinedAt),
        ],
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 1),
      );

      expect(group.groupName, 'Test Group');
      expect(group.memberCount, 3);
    });

    test('isOwner checks correctly', () {
      final group = Group(id: 'g1', groupName: 'Test', createdBy: 'user1', createdAt: DateTime(2024), updatedAt: DateTime(2024));

      expect(group.isOwner('user1'), true);
      expect(group.isOwner('user2'), false);
    });

    test('isAdmin checks member role', () {
      final joinedAt = DateTime(2024);
      final group = Group(
        id: 'g1',
        groupName: 'Test',
        createdBy: 'user1',
        members: [
          GroupMember(userId: 'user1', displayName: 'Owner', role: 'owner', joinedAt: joinedAt),
          GroupMember(userId: 'user2', displayName: 'Admin', role: 'admin', joinedAt: joinedAt),
          GroupMember(userId: 'user3', displayName: 'Member', role: 'member', joinedAt: joinedAt),
        ],
        createdAt: DateTime(2024),
        updatedAt: DateTime(2024),
      );

      expect(group.isAdmin('user1'), true); // owner is admin
      expect(group.isAdmin('user2'), true);
      expect(group.isAdmin('user3'), false);
    });

    test('copyWith updates fields', () {
      final group = Group(id: 'g1', groupName: 'Old Name', createdBy: 'user1', createdAt: DateTime(2024), updatedAt: DateTime(2024));

      final updated = group.copyWith(groupName: 'New Name', isPublic: true);
      expect(updated.groupName, 'New Name');
      expect(updated.isPublic, true);
      expect(updated.id, 'g1');
    });
  });
}
