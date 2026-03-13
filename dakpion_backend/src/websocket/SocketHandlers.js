'use strict';

const chatService = require('../services/ChatService');
const presenceService = require('../services/PresenceService');
const analyticsService = require('../services/AnalyticsService');
const notificationService = require('../services/NotificationService');
const conversationRepository = require('../repositories/ConversationRepository');
const config = require('../config');
const logger = require('../utils/logger');
const { v4: uuidv4 } = require('uuid');

const SERVER_ID = process.env.HOSTNAME || uuidv4().substring(0, 8);

class SocketHandlers {
    constructor(io) {
        this.io = io;
    }

    async handleConnection(socket) {
        const { userId, deviceId } = socket;
        logger.info(`User connected: ${userId} (socket: ${socket.id})`);

        // Join user's personal room for targeted messages
        socket.join(`user:${userId}`);

        // Set online presence
        await presenceService.setOnline(userId);
        await presenceService.setUserSocket(userId, SERVER_ID, socket.id);
        await analyticsService.trackUserConnection(userId);

        // Join all conversation rooms
        await this._joinConversationRooms(socket, userId);

        // Deliver undelivered messages
        await this._deliverPendingMessages(socket, userId);

        // Broadcast online status to contacts
        this._broadcastPresence(userId, 'online');

        // Register event handlers
        this._registerMessageHandlers(socket);
        this._registerPresenceHandlers(socket);
        this._registerConversationHandlers(socket);
        this._registerTypingHandlers(socket);

        // Heartbeat
        socket.on('heartbeat', async () => {
            await presenceService.heartbeat(userId);
        });

        // Disconnect
        socket.on('disconnect', async (reason) => {
            logger.info(`User disconnected: ${userId} (reason: ${reason})`);
            await presenceService.setOffline(userId);
            await presenceService.removeUserSocket(userId);
            this._broadcastPresence(userId, 'offline');
        });

        // Error handling
        socket.on('error', (error) => {
            logger.error(`Socket error for user ${userId}:`, error.message);
        });
    }

    _registerMessageHandlers(socket) {
        const { userId } = socket;

        // Send message
        socket.on('message:send', async (data, callback) => {
            try {
                const message = await chatService.sendMessage(userId, data.conversation_id, {
                    content: data.content,
                    message_type: data.message_type || 'text',
                    media: data.media,
                    location: data.location,
                    reply_to: data.reply_to,
                    forwarded_from: data.forwarded_from,
                    mentions: data.mentions,
                    client_message_id: data.client_message_id,
                });

                // Acknowledge to sender
                if (callback) callback({ success: true, message });

                // Broadcast to conversation participants
                this.io.to(`conv:${data.conversation_id}`)
                    .except(`user:${userId}`)
                    .emit('message:new', {
                        message,
                        conversation_id: data.conversation_id,
                    });

                // Send notifications to offline users
                const participantIds = await conversationRepository.getParticipantIds(data.conversation_id);
                const offlineRecipients = [];
                for (const pid of participantIds) {
                    if (pid.toString() === userId.toString()) continue;
                    const presence = await presenceService.getPresence(pid.toString());
                    if (presence.status !== 'online') {
                        offlineRecipients.push(pid);
                    }
                }

                if (offlineRecipients.length > 0) {
                    const preview = data.content
                        ? data.content.substring(0, 100)
                        : `Sent ${data.message_type || 'a message'}`;
                    await notificationService.notifyNewMessage(
                        'New Message',
                        offlineRecipients,
                        data.conversation_id,
                        preview,
                    );
                }

                // Track analytics
                await analyticsService.trackMessage(data.conversation_id, userId);
            } catch (error) {
                logger.error('message:send error:', error.message);
                if (callback) callback({ success: false, error: error.message });
            }
        });

        // Message delivered acknowledgement
        socket.on('message:delivered', async (data) => {
            try {
                await chatService.markAsDelivered(data.conversation_id, userId, data.message_ids);

                // Notify sender
                this.io.to(`conv:${data.conversation_id}`).emit('message:status', {
                    conversation_id: data.conversation_id,
                    message_ids: data.message_ids,
                    status: 'delivered',
                    user_id: userId,
                });
            } catch (error) {
                logger.error('message:delivered error:', error.message);
            }
        });

        // Message read acknowledgement
        socket.on('message:read', async (data) => {
            try {
                await chatService.markAsRead(data.conversation_id, userId, data.message_id);

                this.io.to(`conv:${data.conversation_id}`).emit('message:status', {
                    conversation_id: data.conversation_id,
                    message_id: data.message_id,
                    status: 'read',
                    user_id: userId,
                });
            } catch (error) {
                logger.error('message:read error:', error.message);
            }
        });

        // Edit message
        socket.on('message:edit', async (data, callback) => {
            try {
                const message = await chatService.editMessage(data.message_id, userId, data.content);
                if (callback) callback({ success: true, message });

                this.io.to(`conv:${data.conversation_id}`).emit('message:edited', {
                    conversation_id: data.conversation_id,
                    message,
                });
            } catch (error) {
                if (callback) callback({ success: false, error: error.message });
            }
        });

        // Delete message
        socket.on('message:delete', async (data, callback) => {
            try {
                await chatService.deleteMessage(data.message_id, userId, data.for_everyone);
                if (callback) callback({ success: true });

                if (data.for_everyone) {
                    this.io.to(`conv:${data.conversation_id}`).emit('message:deleted', {
                        conversation_id: data.conversation_id,
                        message_id: data.message_id,
                        for_everyone: true,
                    });
                }
            } catch (error) {
                if (callback) callback({ success: false, error: error.message });
            }
        });

        // Reaction
        socket.on('message:react', async (data, callback) => {
            try {
                const message = await chatService.addReaction(data.message_id, userId, data.emoji);
                if (callback) callback({ success: true });

                this.io.to(`conv:${data.conversation_id}`).emit('message:reaction', {
                    conversation_id: data.conversation_id,
                    message_id: data.message_id,
                    user_id: userId,
                    emoji: data.emoji,
                });
            } catch (error) {
                if (callback) callback({ success: false, error: error.message });
            }
        });
    }

    _registerPresenceHandlers(socket) {
        const { userId } = socket;

        socket.on('presence:get', async (data, callback) => {
            try {
                if (data.user_ids) {
                    const presence = await presenceService.getBulkPresence(data.user_ids);
                    if (callback) callback({ success: true, presence });
                } else if (data.user_id) {
                    const presence = await presenceService.getPresence(data.user_id);
                    if (callback) callback({ success: true, presence });
                }
            } catch (error) {
                if (callback) callback({ success: false, error: error.message });
            }
        });

        socket.on('presence:away', async () => {
            await presenceService.setAway(userId);
            this._broadcastPresence(userId, 'away');
        });
    }

    _registerTypingHandlers(socket) {
        const { userId } = socket;

        socket.on('typing:start', async (data) => {
            await presenceService.setTyping(userId, data.conversation_id);
            socket.to(`conv:${data.conversation_id}`).emit('typing:update', {
                conversation_id: data.conversation_id,
                user_id: userId,
                is_typing: true,
            });
        });

        socket.on('typing:stop', async (data) => {
            await presenceService.clearTyping(userId, data.conversation_id);
            socket.to(`conv:${data.conversation_id}`).emit('typing:update', {
                conversation_id: data.conversation_id,
                user_id: userId,
                is_typing: false,
            });
        });
    }

    _registerConversationHandlers(socket) {
        const { userId } = socket;

        // Join a new conversation room
        socket.on('conversation:join', async (data) => {
            socket.join(`conv:${data.conversation_id}`);
        });

        // Leave a conversation room
        socket.on('conversation:leave', async (data) => {
            socket.leave(`conv:${data.conversation_id}`);
        });
    }

    async _joinConversationRooms(socket, userId) {
        try {
            const result = await conversationRepository.findUserConversations(userId, 1, 200);
            for (const conv of result.docs) {
                socket.join(`conv:${conv._id}`);
            }
            logger.debug(`User ${userId} joined ${result.docs.length} conversation rooms`);
        } catch (error) {
            logger.error(`Failed to join conversation rooms for ${userId}:`, error.message);
        }
    }

    async _deliverPendingMessages(socket, userId) {
        try {
            const messages = await chatService.getUndeliveredMessages(userId);
            if (messages.length > 0) {
                socket.emit('messages:pending', { messages });
                logger.debug(`Delivered ${messages.length} pending messages to ${userId}`);
            }
        } catch (error) {
            logger.error(`Failed to deliver pending messages to ${userId}:`, error.message);
        }
    }

    async _broadcastPresence(userId, status) {
        try {
            // Get user's conversations and broadcast to all participants
            const result = await conversationRepository.findUserConversations(userId, 1, 100);
            for (const conv of result.docs) {
                this.io.to(`conv:${conv._id}`).emit('presence:update', {
                    user_id: userId,
                    status,
                    last_seen: new Date().toISOString(),
                });
            }
        } catch (error) {
            logger.error(`Failed to broadcast presence for ${userId}:`, error.message);
        }
    }
}

module.exports = SocketHandlers;
