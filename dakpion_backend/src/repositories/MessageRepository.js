'use strict';

const BaseRepository = require('./BaseRepository');
const Message = require('../models/Message');

class MessageRepository extends BaseRepository {
    constructor() {
        super(Message);
    }

    async getConversationMessages(conversationId, options = {}) {
        const {
            limit = 50,
            before, // cursor: sequence_number
            after,
            messageTypes,
        } = options;

        const filter = {
            conversation_id: conversationId,
            deleted_for_everyone: false,
        };

        if (before) filter.sequence_number = { $lt: before };
        if (after) filter.sequence_number = { ...(filter.sequence_number || {}), $gt: after };
        if (messageTypes) filter.message_type = { $in: messageTypes };

        return this.model
            .find(filter)
            .sort({ sequence_number: -1 })
            .limit(limit)
            .populate('sender_id', 'username display_name profile_picture')
            .exec();
    }

    async getNextSequenceNumber(conversationId) {
        const lastMessage = await this.model
            .findOne({ conversation_id: conversationId })
            .sort({ sequence_number: -1 })
            .select('sequence_number')
            .lean();

        return lastMessage ? lastMessage.sequence_number + 1 : 1;
    }

    async createMessage(data) {
        const sequenceNumber = await this.getNextSequenceNumber(data.conversation_id);
        return this.create({
            ...data,
            sequence_number: sequenceNumber,
        });
    }

    async findByClientMessageId(clientMessageId, senderId) {
        return this.findOne({
            client_message_id: clientMessageId,
            sender_id: senderId,
        });
    }

    async updateMessageStatus(messageId, status) {
        return this.updateById(messageId, { status });
    }

    async updateDeliveryStatus(messageId, userId, status) {
        // Check if delivery status entry exists for this user
        const exists = await this.exists({
            _id: messageId,
            'delivery_status.user_id': userId,
        });

        if (exists) {
            return this.model.updateOne(
                { _id: messageId, 'delivery_status.user_id': userId },
                { $set: { 'delivery_status.$.status': status, 'delivery_status.$.timestamp': new Date() } },
            );
        }

        return this.model.updateOne(
            { _id: messageId },
            {
                $push: {
                    delivery_status: { user_id: userId, status, timestamp: new Date() },
                },
            },
        );
    }

    async markMessagesAsDelivered(conversationId, userId, messageIds) {
        const bulkOps = messageIds.map((msgId) => ({
            updateOne: {
                filter: { _id: msgId, conversation_id: conversationId },
                update: {
                    $push: {
                        delivery_status: {
                            $each: [{ user_id: userId, status: 'delivered', timestamp: new Date() }],
                        },
                    },
                },
            },
        }));
        return this.bulkWrite(bulkOps);
    }

    async markMessagesAsRead(conversationId, userId, upToSequenceNumber) {
        return this.model.updateMany(
            {
                conversation_id: conversationId,
                sender_id: { $ne: userId },
                sequence_number: { $lte: upToSequenceNumber },
            },
            {
                $addToSet: {
                    delivery_status: { user_id: userId, status: 'read', timestamp: new Date() },
                },
            },
        );
    }

    async editMessage(messageId, senderId, newContent) {
        return this.model.findOneAndUpdate(
            { _id: messageId, sender_id: senderId },
            {
                $set: {
                    content: newContent,
                    edited: true,
                    edited_at: new Date(),
                },
            },
            { new: true },
        );
    }

    async deleteForUser(messageId, userId) {
        return this.model.findByIdAndUpdate(messageId, {
            $addToSet: { deleted_for: userId },
        });
    }

    async deleteForEveryone(messageId, senderId) {
        return this.model.findOneAndUpdate(
            { _id: messageId, sender_id: senderId },
            {
                $set: {
                    deleted_for_everyone: true,
                    content: 'This message was deleted',
                },
            },
            { new: true },
        );
    }

    async addReaction(messageId, userId, emoji) {
        // Remove existing reaction from user, then add new
        await this.model.updateOne(
            { _id: messageId },
            { $pull: { reactions: { user_id: userId } } },
        );
        return this.model.findByIdAndUpdate(
            messageId,
            { $push: { reactions: { user_id: userId, emoji } } },
            { new: true },
        );
    }

    async removeReaction(messageId, userId) {
        return this.model.findByIdAndUpdate(
            messageId,
            { $pull: { reactions: { user_id: userId } } },
            { new: true },
        );
    }

    async getMediaMessages(conversationId, mediaType, limit = 20, skip = 0) {
        const filter = {
            conversation_id: conversationId,
            deleted_for_everyone: false,
        };
        if (mediaType) {
            filter.message_type = mediaType;
        } else {
            filter.message_type = { $in: ['image', 'video', 'audio', 'file'] };
        }

        return this.model
            .find(filter)
            .sort({ created_at: -1 })
            .skip(skip)
            .limit(limit)
            .select('sender_id message_type media created_at')
            .populate('sender_id', 'username display_name');
    }

    async getUndeliveredMessages(userId, conversationIds) {
        return this.model.find({
            conversation_id: { $in: conversationIds },
            sender_id: { $ne: userId },
            'delivery_status.user_id': { $ne: userId },
            deleted_for_everyone: false,
        });
    }

    async countUnreadMessages(conversationId, userId, afterSequenceNumber) {
        return this.count({
            conversation_id: conversationId,
            sender_id: { $ne: userId },
            sequence_number: { $gt: afterSequenceNumber || 0 },
            deleted_for_everyone: false,
        });
    }
}

module.exports = new MessageRepository();
