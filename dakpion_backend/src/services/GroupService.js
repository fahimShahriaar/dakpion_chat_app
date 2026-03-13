'use strict';

const conversationRepository = require('../repositories/ConversationRepository');
const { NotFoundError, ForbiddenError, BadRequestError } = require('../utils/errors');
const config = require('../config');
const logger = require('../utils/logger');

class GroupService {
    async createGroup(creatorId, groupData, memberIds = []) {
        if (memberIds.length + 1 > config.app.maxGroupMembers) {
            throw new BadRequestError(`Group cannot exceed ${config.app.maxGroupMembers} members`);
        }

        const conversation = await conversationRepository.createGroupConversation(
            creatorId,
            {
                group_name: groupData.group_name,
                description: groupData.description,
                profile_picture: groupData.profile_picture,
                is_public: groupData.is_public || false,
            },
            memberIds,
        );

        logger.info(`Group created: ${conversation._id} by user ${creatorId}`);
        return conversation;
    }

    async getGroup(groupId, userId) {
        const isParticipant = await conversationRepository.isParticipant(groupId, userId);
        if (!isParticipant) throw new ForbiddenError('Not a member of this group');

        const group = await conversationRepository.findById(groupId);
        if (!group || group.type !== 'group') throw new NotFoundError('Group not found');
        return group;
    }

    async updateGroup(groupId, userId, updates) {
        const isAdmin = await conversationRepository.isAdmin(groupId, userId);
        if (!isAdmin) throw new ForbiddenError('Only admins can update group');

        const allowedUpdates = {};
        if (updates.group_name) allowedUpdates['group_info.group_name'] = updates.group_name;
        if (updates.description !== undefined) allowedUpdates['group_info.description'] = updates.description;
        if (updates.profile_picture) allowedUpdates['group_info.profile_picture'] = updates.profile_picture;
        if (updates.is_public !== undefined) allowedUpdates['group_info.is_public'] = updates.is_public;

        return conversationRepository.updateById(groupId, { $set: allowedUpdates });
    }

    async addMembers(groupId, adminId, userIds) {
        const isAdmin = await conversationRepository.isAdmin(groupId, adminId);
        if (!isAdmin) throw new ForbiddenError('Only admins can add members');

        const group = await conversationRepository.findById(groupId);
        if (!group) throw new NotFoundError('Group not found');

        const currentCount = group.participants.length;
        if (currentCount + userIds.length > config.app.maxGroupMembers) {
            throw new BadRequestError(`Adding these members would exceed the ${config.app.maxGroupMembers} member limit`);
        }

        // Filter out users already in the group
        const existingIds = group.participants.map((p) => p.user_id.toString());
        const newUserIds = userIds.filter((id) => !existingIds.includes(id.toString()));

        let updated = group;
        for (const userId of newUserIds) {
            updated = await conversationRepository.addParticipant(groupId, userId);
        }

        return updated;
    }

    async removeMember(groupId, adminId, userId) {
        const isAdmin = await conversationRepository.isAdmin(groupId, adminId);
        if (!isAdmin) throw new ForbiddenError('Only admins can remove members');

        // Cannot remove owner
        const group = await conversationRepository.findById(groupId);
        const target = group.participants.find((p) => p.user_id.toString() === userId.toString());
        if (target && target.role === 'owner') {
            throw new ForbiddenError('Cannot remove the group owner');
        }

        return conversationRepository.removeParticipant(groupId, userId);
    }

    async leaveGroup(groupId, userId) {
        const group = await conversationRepository.findById(groupId);
        if (!group) throw new NotFoundError('Group not found');

        const participant = group.participants.find(
            (p) => p.user_id.toString() === userId.toString(),
        );
        if (!participant) throw new BadRequestError('Not a member of this group');

        // If owner leaves, transfer ownership
        if (participant.role === 'owner') {
            const admins = group.participants.filter(
                (p) => p.role === 'admin' && p.user_id.toString() !== userId.toString(),
            );
            const members = group.participants.filter(
                (p) => p.user_id.toString() !== userId.toString(),
            );

            if (members.length > 0) {
                const newOwner = admins.length > 0 ? admins[0] : members[0];
                await conversationRepository.updateParticipantRole(groupId, newOwner.user_id, 'owner');
            }
        }

        return conversationRepository.removeParticipant(groupId, userId);
    }

    async promoteToAdmin(groupId, ownerId, userId) {
        const group = await conversationRepository.findById(groupId);
        const owner = group.participants.find(
            (p) => p.user_id.toString() === ownerId.toString(),
        );
        if (!owner || owner.role !== 'owner') {
            throw new ForbiddenError('Only the group owner can promote admins');
        }

        return conversationRepository.updateParticipantRole(groupId, userId, 'admin');
    }

    async demoteAdmin(groupId, ownerId, userId) {
        const group = await conversationRepository.findById(groupId);
        const owner = group.participants.find(
            (p) => p.user_id.toString() === ownerId.toString(),
        );
        if (!owner || owner.role !== 'owner') {
            throw new ForbiddenError('Only the group owner can demote admins');
        }

        return conversationRepository.updateParticipantRole(groupId, userId, 'member');
    }

    async getUserGroups(userId) {
        return conversationRepository.getGroupConversations(userId);
    }

    async getGroupMembers(groupId, userId) {
        const isParticipant = await conversationRepository.isParticipant(groupId, userId);
        if (!isParticipant) throw new ForbiddenError('Not a member of this group');

        const group = await conversationRepository.findById(groupId);
        if (!group) throw new NotFoundError('Group not found');

        return group.participants;
    }
}

module.exports = new GroupService();
