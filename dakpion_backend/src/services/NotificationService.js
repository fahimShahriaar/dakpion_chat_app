'use strict';

const notificationRepository = require('../repositories/NotificationRepository');
const userRepository = require('../repositories/UserRepository');
const logger = require('../utils/logger');

class NotificationService {
    constructor() {
        this.firebaseAdmin = null;
    }

    async initialize() {
        try {
            const admin = require('firebase-admin');
            const config = require('../config');

            if (config.firebase.credentialsPath) {
                const fs = require('fs');
                if (fs.existsSync(config.firebase.credentialsPath)) {
                    admin.initializeApp({
                        credential: admin.credential.cert(require(config.firebase.credentialsPath)),
                        projectId: config.firebase.projectId,
                    });
                    this.firebaseAdmin = admin;
                    logger.info('Firebase Admin initialized');
                }
            }
        } catch (error) {
            logger.warn('Firebase Admin initialization skipped:', error.message);
        }
    }

    async createNotification(userId, notificationData) {
        const notification = await notificationRepository.create({
            user_id: userId,
            type: notificationData.type,
            title: notificationData.title,
            body: notificationData.body,
            data: notificationData.data,
        });

        // Send push notification
        await this._sendPushNotification(userId, notification);

        return notification;
    }

    async createBulkNotifications(userIds, notificationData) {
        const notifications = userIds.map((userId) => ({
            user_id: userId,
            type: notificationData.type,
            title: notificationData.title,
            body: notificationData.body,
            data: notificationData.data,
        }));

        const created = await Promise.all(
            notifications.map((n) => notificationRepository.create(n)),
        );

        // Send push notifications in parallel
        await Promise.allSettled(
            userIds.map((userId) => this._sendPushNotification(userId, notificationData)),
        );

        return created;
    }

    async getUserNotifications(userId, page, limit) {
        return notificationRepository.getUserNotifications(userId, page, limit);
    }

    async getUnreadCount(userId) {
        return notificationRepository.getUnreadCount(userId);
    }

    async markAsRead(notificationId, userId) {
        return notificationRepository.markAsRead(notificationId, userId);
    }

    async markAllAsRead(userId) {
        return notificationRepository.markAllAsRead(userId);
    }

    async _sendPushNotification(userId, notification) {
        if (!this.firebaseAdmin) return;

        try {
            const devices = await userRepository.getActiveDevices(userId);
            const tokens = devices
                .filter((d) => d.push_token)
                .map((d) => d.push_token);

            if (tokens.length === 0) return;

            const message = {
                notification: {
                    title: notification.title,
                    body: notification.body,
                },
                data: {
                    type: notification.type,
                    ...(notification.data ? Object.fromEntries(
                        Object.entries(notification.data)
                            .filter(([, v]) => v != null)
                            .map(([k, v]) => [k, String(v)]),
                    ) : {}),
                },
                tokens,
            };

            const response = await this.firebaseAdmin.messaging().sendEachForMulticast(message);
            logger.debug(`Push notifications sent: ${response.successCount}/${tokens.length}`);

            // Clean up invalid tokens
            if (response.failureCount > 0) {
                response.responses.forEach((resp, idx) => {
                    if (!resp.success && resp.error?.code === 'messaging/registration-token-not-registered') {
                        logger.debug(`Removing invalid push token for device idx ${idx}`);
                    }
                });
            }
        } catch (error) {
            logger.error('Push notification error:', error.message);
        }
    }

    // Notification for new message
    async notifyNewMessage(senderName, recipientIds, conversationId, messagePreview) {
        return this.createBulkNotifications(recipientIds, {
            type: 'new_message',
            title: senderName,
            body: messagePreview,
            data: { conversation_id: conversationId },
        });
    }

    // Notification for mentions
    async notifyMention(senderName, mentionedUserIds, conversationId) {
        return this.createBulkNotifications(mentionedUserIds, {
            type: 'mention',
            title: 'You were mentioned',
            body: `${senderName} mentioned you`,
            data: { conversation_id: conversationId },
        });
    }

    // Notification for group addition
    async notifyGroupAdded(userId, groupName, conversationId) {
        return this.createNotification(userId, {
            type: 'group_added',
            title: 'Added to group',
            body: `You were added to ${groupName}`,
            data: { conversation_id: conversationId },
        });
    }
}

module.exports = new NotificationService();
