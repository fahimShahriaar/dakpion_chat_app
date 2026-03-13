'use strict';

const { Kafka, logLevel } = require('kafkajs');
const config = require('./index');
const logger = require('../utils/logger');

class KafkaClient {
    constructor() {
        this.kafka = null;
        this.producer = null;
        this.consumers = new Map();
        this.admin = null;
    }

    async connect() {
        this.kafka = new Kafka({
            clientId: config.kafka.clientId,
            brokers: config.kafka.brokers,
            logLevel: logLevel.WARN,
            retry: {
                initialRetryTime: 300,
                retries: 10,
                maxRetryTime: 30000,
                factor: 2,
            },
            connectionTimeout: 10000,
            requestTimeout: 30000,
        });

        // Initialize producer
        this.producer = this.kafka.producer({
            allowAutoTopicCreation: true,
            transactionTimeout: 30000,
            idempotent: true,
            maxInFlightRequests: 5,
        });

        await this.producer.connect();
        logger.info('Kafka producer connected');

        // Initialize admin for topic management
        this.admin = this.kafka.admin();
        await this.admin.connect();
        await this._ensureTopics();
        logger.info('Kafka admin connected and topics ensured');
    }

    async _ensureTopics() {
        const existingTopics = await this.admin.listTopics();
        const topicsToCreate = Object.values(config.kafka.topics)
            .filter((topic) => !existingTopics.includes(topic))
            .map((topic) => ({
                topic,
                numPartitions: 12,
                replicationFactor: 1, // Set to 3 in production with multiple brokers
                configEntries: [
                    { name: 'retention.ms', value: '604800000' }, // 7 days
                    { name: 'cleanup.policy', value: 'delete' },
                ],
            }));

        if (topicsToCreate.length > 0) {
            await this.admin.createTopics({ topics: topicsToCreate });
            logger.info(`Created Kafka topics: ${topicsToCreate.map((t) => t.topic).join(', ')}`);
        }
    }

    async createConsumer(groupId, topics, handler) {
        const consumer = this.kafka.consumer({
            groupId: `${config.kafka.groupId}-${groupId}`,
            sessionTimeout: 30000,
            heartbeatInterval: 3000,
            maxBytesPerPartition: 1048576, // 1MB
            retry: { retries: 5 },
        });

        await consumer.connect();
        for (const topic of topics) {
            await consumer.subscribe({ topic, fromBeginning: false });
        }

        await consumer.run({
            eachMessage: async ({ topic, partition, message }) => {
                try {
                    const value = JSON.parse(message.value.toString());
                    await handler(topic, partition, value, message);
                } catch (error) {
                    logger.error(`Kafka consumer error [${topic}:${partition}]:`, error);
                    // Send to dead letter queue
                    await this.sendToDeadLetterQueue(topic, message, error);
                }
            },
        });

        this.consumers.set(groupId, consumer);
        logger.info(`Kafka consumer '${groupId}' subscribed to: ${topics.join(', ')}`);
        return consumer;
    }

    async produce(topic, messages) {
        return this.producer.send({
            topic,
            messages: messages.map((msg) => ({
                key: msg.key || undefined,
                value: JSON.stringify(msg.value),
                headers: msg.headers || {},
                partition: msg.partition,
            })),
        });
    }

    async sendToDeadLetterQueue(originalTopic, message, error) {
        try {
            await this.produce(config.kafka.topics.deadLetter, [
                {
                    value: {
                        originalTopic,
                        originalMessage: message.value.toString(),
                        error: error.message,
                        timestamp: new Date().toISOString(),
                    },
                },
            ]);
        } catch (dlqError) {
            logger.error('Failed to send to dead letter queue:', dlqError);
        }
    }

    async disconnect() {
        const disconnects = [];
        if (this.producer) disconnects.push(this.producer.disconnect());
        if (this.admin) disconnects.push(this.admin.disconnect());
        for (const [, consumer] of this.consumers) {
            disconnects.push(consumer.disconnect());
        }
        await Promise.all(disconnects);
        logger.info('Kafka connections closed');
    }
}

module.exports = new KafkaClient();
