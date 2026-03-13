'use strict';

const conversationRepository = require('../repositories/ConversationRepository');
const messageRepository = require('../repositories/MessageRepository');
const { NotFoundError, ForbiddenError, BadRequestError } = require('../utils/errors');
const config = require('../config');
const logger = require('../utils/logger');

class ChatService {
    async getOrCreatePrivateConversation(userId1, userId2) {
        let conversation = await conversationRepository.findPrivateConversation(userId1, userId2);
        if (!conversation) {
            conversation = await conversationRepository.createPrivateConversation(userId1, userId2);
        }
        return conversation;
    }

    async getUserConversations(userId, page = 1, limit = 30) {
        return conversationRepository.findUserConversations(userId, page, limit);
    }

    async getConversation(conversationId, userId) {
        const isParticipant = await conversationRepository.isParticipant(conversationId, userId);
        if (!isParticipant) throw new ForbiddenError('Not a participant in this conversation');

        const conversation = await conversationRepository.findById(conversationId);
        if (!conversation) throw new NotFoundError('Conversation not found');
        return conversation;
    }

    async getConversationMessages(conversationId, userId, options = {}) {
        const isParticipant = await conversationRepository.isParticipant(conversationId, userId);
        if (!isParticipant) throw new ForbiddenError('Not a participant in this conversation');

        const messages = await messageRepository.getConversationMessages(conversationId, options);
        // Filter out messages deleted by this user
        return messages.filter((msg) => !msg.deleted_for.includes(userId));
    }

    async sendMessage(senderId, conversationId, messageData) {
        const isParticipant = await conversationRepository.isParticipant(conversationId, senderId);
        if (!isParticipant) throw new ForbiddenError('Not a participant in this conversation');

        // Deduplication check
        if (messageData.client_message_id) {
            const existing = await messageRepository.findByClientMessageId(
                messageData.client_message_id,
                senderId,
            );
            if (existing) return existing;
        }

        // Validate message length
        if (messageData.content && messageData.content.length > config.app.maxMessageLength) {
            throw new BadRequestError(`Message exceeds max length of ${config.app.maxMessageLength}`);
        }

        const message = await messageRepository.createMessage({
            conversation_id: conversationId,
            sender_id: senderId,
            content: messageData.content,
            message_type: messageData.message_type || 'text',
            media: messageData.media,
            location: messageData.location,
            reply_to: messageData.reply_to,
            forwarded_from: messageData.forwarded_from,
            mentions: messageData.mentions,
            client_message_id: messageData.client_message_id,
            status: 'sent',
        });

        // Update conversation's last message
        await conversationRepository.updateLastMessage(conversationId, {
            message_id: message._id,
            content: message.content,
            sender_id: senderId,
            message_type: message.message_type,
            timestamp: message.created_at,
        });

        // Increment unread count for other participants
        await conversationRepository.incrementUnreadCount(conversationId, senderId);

        return message;
    }

    async editMessage(messageId, userId, newContent) {
        const message = await messageRepository.editMessage(messageId, userId, newContent);
        if (!message) throw new NotFoundError('Message not found or not authorized');
        return message;
    }

    async deleteMessage(messageId, userId, forEveryone = false) {
        if (forEveryone) {
            const message = await messageRepository.deleteForEveryone(messageId, userId);
            if (!message) throw new NotFoundError('Message not found or not authorized');
            return message;
        }
        return messageRepository.deleteForUser(messageId, userId);
    }

    async markAsRead(conversationId, userId, messageId) {
        const message = await messageRepository.findById(messageId);
        if (!message) return;

        await Promise.all([
            messageRepository.markMessagesAsRead(conversationId, userId, message.sequence_number),
            conversationRepository.updateLastReadMessage(conversationId, userId, messageId),
        ]);
    }

    async markAsDelivered(conversationId, userId, messageIds) {
        return messageRepository.markMessagesAsDelivered(conversationId, userId, messageIds);
    }

    async addReaction(messageId, userId, emoji) {
        return messageRepository.addReaction(messageId, userId, emoji);
    }

    async removeReaction(messageId, userId) {
        return messageRepository.removeReaction(messageId, userId);
    }

    async pinMessage(conversationId, userId, messageId) {
        const isAdmin = await conversationRepository.isAdmin(conversationId, userId);
        const conv = await conversationRepository.findById(conversationId);
        if (conv.type === 'group' && !isAdmin) {
            throw new ForbiddenError('Only admins can pin messages');
        }
        return conversationRepository.pinMessage(conversationId, messageId);
    }

    async unpinMessage(conversationId, userId, messageId) {
        const isAdmin = await conversationRepository.isAdmin(conversationId, userId);
        const conv = await conversationRepository.findById(conversationId);
        if (conv.type === 'group' && !isAdmin) {
            throw new ForbiddenError('Only admins can unpin messages');
        }
        return conversationRepository.unpinMessage(conversationId, messageId);
    }

    async muteConversation(conversationId, userId, duration) {
        const until = duration ? new Date(Date.now() + duration) : null;
        return conversationRepository.muteConversation(conversationId, userId, until);
    }

    async getMediaMessages(conversationId, userId, mediaType, page, limit) {
        const isParticipant = await conversationRepository.isParticipant(conversationId, userId);
        if (!isParticipant) throw new ForbiddenError('Not a participant');
        const skip = (page - 1) * limit;
        return messageRepository.getMediaMessages(conversationId, mediaType, limit, skip);
    }

    async getUndeliveredMessages(userId) {
        const conversations = await conversationRepository.findUserConversations(userId, 1, 100);
        const conversationIds = conversations.docs.map((c) => c._id);
        return messageRepository.getUndeliveredMessages(userId, conversationIds);
    }
}

module.exports = new ChatService();
