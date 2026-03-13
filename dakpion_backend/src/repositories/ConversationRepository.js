'use strict';

const BaseRepository = require('./BaseRepository');
const Conversation = require('../models/Conversation');

class ConversationRepository extends BaseRepository {
    constructor() {
        super(Conversation);
    }

    async findUserConversations(userId, page = 1, limit = 30) {
        const skip = (page - 1) * limit;
        const filter = {
            'participants.user_id': userId,
            is_active: true,
        };

        const [docs, total] = await Promise.all([
            this.model
                .find(filter)
                .sort({ 'last_message.timestamp': -1, updated_at: -1 })
                .skip(skip)
                .limit(limit)
                .populate('participants.user_id', 'username display_name profile_picture status last_seen')
                .exec(),
            this.count(filter),
        ]);

        return {
            docs,
            total,
            page,
            limit,
            totalPages: Math.ceil(total / limit),
            hasNextPage: page * limit < total,
        };
    }

    async findPrivateConversation(userId1, userId2) {
        return Conversation.findPrivateConversation(userId1, userId2);
    }

    async createPrivateConversation(userId1, userId2) {
        return this.create({
            type: 'private',
            participants: [
                { user_id: userId1, role: 'member' },
                { user_id: userId2, role: 'member' },
            ],
        });
    }

    async createGroupConversation(creatorId, groupInfo, memberIds) {
        const participants = [
            { user_id: creatorId, role: 'owner' },
            ...memberIds
                .filter((id) => id.toString() !== creatorId.toString())
                .map((id) => ({ user_id: id, role: 'member' })),
        ];

        return this.create({
            type: 'group',
            participants,
            group_info: {
                ...groupInfo,
                created_by: creatorId,
            },
        });
    }

    async addParticipant(conversationId, userId, role = 'member') {
        return this.model.findByIdAndUpdate(
            conversationId,
            {
                $push: {
                    participants: { user_id: userId, role, joined_at: new Date() },
                },
            },
            { new: true },
        );
    }

    async removeParticipant(conversationId, userId) {
        return this.model.findByIdAndUpdate(
            conversationId,
            { $pull: { participants: { user_id: userId } } },
            { new: true },
        );
    }

    async updateParticipantRole(conversationId, userId, role) {
        return this.model.findOneAndUpdate(
            { _id: conversationId, 'participants.user_id': userId },
            { $set: { 'participants.$.role': role } },
            { new: true },
        );
    }

    async updateLastMessage(conversationId, messageData) {
        return this.model.findByIdAndUpdate(conversationId, {
            $set: { last_message: messageData },
            $inc: { 'metadata.total_messages': 1 },
        });
    }

    async incrementUnreadCount(conversationId, excludeUserId) {
        return this.model.updateOne(
            { _id: conversationId },
            {
                $inc: {
                    'participants.$[elem].unread_count': 1,
                },
            },
            {
                arrayFilters: [{ 'elem.user_id': { $ne: excludeUserId } }],
            },
        );
    }

    async resetUnreadCount(conversationId, userId) {
        return this.model.updateOne(
            { _id: conversationId, 'participants.user_id': userId },
            { $set: { 'participants.$.unread_count': 0 } },
        );
    }

    async updateLastReadMessage(conversationId, userId, messageId) {
        return this.model.updateOne(
            { _id: conversationId, 'participants.user_id': userId },
            {
                $set: {
                    'participants.$.last_read_message_id': messageId,
                    'participants.$.unread_count': 0,
                },
            },
        );
    }

    async isParticipant(conversationId, userId) {
        return this.exists({
            _id: conversationId,
            'participants.user_id': userId,
            is_active: true,
        });
    }

    async isAdmin(conversationId, userId) {
        return this.exists({
            _id: conversationId,
            participants: {
                $elemMatch: {
                    user_id: userId,
                    role: { $in: ['admin', 'owner'] },
                },
            },
        });
    }

    async getParticipantIds(conversationId) {
        const conv = await this.model.findById(conversationId).select('participants.user_id');
        return conv ? conv.participants.map((p) => p.user_id) : [];
    }

    async getGroupConversations(userId) {
        return this.model
            .find({
                type: 'group',
                'participants.user_id': userId,
                is_active: true,
            })
            .select('group_info participants last_message')
            .sort({ 'last_message.timestamp': -1 });
    }

    async muteConversation(conversationId, userId, until) {
        return this.model.updateOne(
            { _id: conversationId, 'participants.user_id': userId },
            { $set: { 'participants.$.muted_until': until } },
        );
    }

    async pinMessage(conversationId, messageId) {
        return this.model.findByIdAndUpdate(conversationId, {
            $addToSet: { pinned_messages: messageId },
        });
    }

    async unpinMessage(conversationId, messageId) {
        return this.model.findByIdAndUpdate(conversationId, {
            $pull: { pinned_messages: messageId },
        });
    }
}

module.exports = new ConversationRepository();
