'use strict';

const kafkaClient = require('../../config/kafka');
const config = require('../../config');
const searchService = require('../../services/SearchService');
const notificationService = require('../../services/NotificationService');
const logger = require('../../utils/logger');

class MessageConsumer {
    async start() {
        // Message consumer - handles indexing and cross-service events
        await kafkaClient.createConsumer(
            'message-processor',
            [config.kafka.topics.messages],
            this._handleMessage.bind(this),
        );

        // Notification consumer
        await kafkaClient.createConsumer(
            'notification-processor',
            [config.kafka.topics.notifications],
            this._handleNotification.bind(this),
        );

        // Analytics consumer
        await kafkaClient.createConsumer(
            'analytics-processor',
            [config.kafka.topics.analytics],
            this._handleAnalytics.bind(this),
        );

        // Moderation consumer
        await kafkaClient.createConsumer(
            'moderation-processor',
            [config.kafka.topics.moderation],
            this._handleModeration.bind(this),
        );

        logger.info('All Kafka consumers started');
    }

    async _handleMessage(topic, partition, value) {
        const { type, payload } = value;

        switch (type) {
            case 'new_message':
                // Index message for search
                await searchService.indexMessage(payload);
                logger.debug(`Indexed message ${payload._id}`);
                break;

            case 'message_status':
                logger.debug(`Message status update: ${payload.message_id} -> ${payload.status}`);
                break;

            default:
                logger.warn(`Unknown message event type: ${type}`);
        }
    }

    async _handleNotification(topic, partition, value) {
        const { type, payload } = value;
        try {
            await notificationService.createNotification(payload.user_id, payload);
            logger.debug(`Notification processed for user ${payload.user_id}`);
        } catch (error) {
            logger.error('Notification processing error:', error.message);
        }
    }

    async _handleAnalytics(topic, partition, value) {
        const { type, payload } = value;
        logger.debug(`Analytics event: ${type}`, payload);
        // Analytics events are primarily tracked in Redis via AnalyticsService
        // This consumer can be used for persistent analytics storage
    }

    async _handleModeration(topic, partition, value) {
        const { type, payload } = value;
        logger.debug(`Moderation event: ${type}`, payload);
        // Auto-moderation logic: spam detection, content scanning, etc.
    }
}

module.exports = new MessageConsumer();
