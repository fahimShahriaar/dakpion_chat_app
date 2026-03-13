'use strict';

const kafkaClient = require('../../config/kafka');
const config = require('../../config');
const logger = require('../../utils/logger');

class MessageProducer {
    async publishMessage(message) {
        await kafkaClient.produce(config.kafka.topics.messages, [
            {
                key: message.conversation_id.toString(),
                value: {
                    type: 'new_message',
                    payload: message,
                    timestamp: new Date().toISOString(),
                },
            },
        ]);
    }

    async publishMessageStatus(conversationId, messageId, userId, status) {
        await kafkaClient.produce(config.kafka.topics.messages, [
            {
                key: conversationId.toString(),
                value: {
                    type: 'message_status',
                    payload: { conversation_id: conversationId, message_id: messageId, user_id: userId, status },
                    timestamp: new Date().toISOString(),
                },
            },
        ]);
    }

    async publishNotification(notification) {
        await kafkaClient.produce(config.kafka.topics.notifications, [
            {
                key: notification.user_id.toString(),
                value: {
                    type: 'notification',
                    payload: notification,
                    timestamp: new Date().toISOString(),
                },
            },
        ]);
    }

    async publishPresenceEvent(userId, status) {
        await kafkaClient.produce(config.kafka.topics.presence, [
            {
                key: userId.toString(),
                value: {
                    type: 'presence_update',
                    payload: { user_id: userId, status },
                    timestamp: new Date().toISOString(),
                },
            },
        ]);
    }

    async publishAnalyticsEvent(eventType, data) {
        await kafkaClient.produce(config.kafka.topics.analytics, [
            {
                value: {
                    type: eventType,
                    payload: data,
                    timestamp: new Date().toISOString(),
                },
            },
        ]);
    }

    async publishMediaEvent(mediaEvent) {
        await kafkaClient.produce(config.kafka.topics.media, [
            {
                key: mediaEvent.media_id,
                value: {
                    type: mediaEvent.type,
                    payload: mediaEvent,
                    timestamp: new Date().toISOString(),
                },
            },
        ]);
    }

    async publishModerationEvent(event) {
        await kafkaClient.produce(config.kafka.topics.moderation, [
            {
                value: {
                    type: event.type,
                    payload: event,
                    timestamp: new Date().toISOString(),
                },
            },
        ]);
    }
}

module.exports = new MessageProducer();
